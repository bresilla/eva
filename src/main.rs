//! Evaa desktop shell binary linking the `morf` Rust library.

mod native;

use std::env;
use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::ExitCode;
use std::time::Instant;

use morf::testing::TestOptions;
use morf::{App, FromValue, IpcClient, Json, LogLevel, Shell, Value};

fn socket_namespace() -> String {
    for var in ["EVAA_NAMESPACE", "EVA_NAMESPACE"] {
        if let Ok(val) = env::var(var)
            && !val.is_empty()
        {
            return val;
        }
    }
    "evaa".to_owned()
}

fn resolve_root() -> PathBuf {
    for var in ["EVAA_ROOT", "EVA_ROOT"] {
        if let Ok(explicit) = env::var(var) {
            let p = PathBuf::from(explicit);
            if p.join("shell/init.lua").is_file() {
                return p;
            }
        }
    }
    if let Ok(cwd) = env::current_dir()
        && cwd.join("shell/init.lua").is_file()
    {
        return cwd;
    }
    if let Ok(exe) = env::current_exe()
        && let Some(dir) = exe.parent()
    {
        for rel in ["../share/evaa", "../share/eva"] {
            let share = dir.join(rel);
            if share.join("shell/init.lua").is_file() {
                return share;
            }
        }
    }
    PathBuf::from(env!("CARGO_MANIFEST_DIR"))
}

fn resolve_target(root: &Path, target: &str) -> Result<PathBuf, String> {
    let candidate = match target {
        "shell" => root.join("shell/init.lua"),
        "lock" => root.join("lock/init.lua"),
        "greet" => root.join("greet/init.lua"),
        other => {
            if let Some(app) = other.strip_prefix("app:") {
                root.join("apps").join(app).join("app.lua")
            } else {
                let direct = PathBuf::from(other);
                if direct.is_file() {
                    direct
                } else {
                    let app_path = root.join("apps").join(other).join("app.lua");
                    if app_path.is_file() {
                        app_path
                    } else {
                        return Err(format!("unknown target `{other}`"));
                    }
                }
            }
        }
    };
    if candidate.is_file() {
        Ok(candidate)
    } else {
        Err(format!("entry script not found: {}", candidate.display()))
    }
}

fn seed_evaa_env() {
    let state_home = env::var("XDG_STATE_HOME").unwrap_or_else(|_| {
        let home = env::var("HOME").unwrap_or_else(|_| "/tmp".to_owned());
        format!("{home}/.local/state")
    });
    if env::var_os("EVA_APPEARANCE").is_none() {
        for sub in [
            "evaa/appearance/appearance.json",
            "eva/appearance/appearance.json",
        ] {
            let appearance = PathBuf::from(&state_home).join(sub);
            if appearance.is_file() {
                // SAFETY: invoked at process startup before host threads spawn.
                unsafe { env::set_var("EVA_APPEARANCE", appearance) };
                break;
            }
        }
    }
    if env::var_os("EVA_SETTINGS").is_none() {
        for sub in ["evaa/settings-path", "eva/settings-path"] {
            let path_file = PathBuf::from(&state_home).join(sub);
            if let Ok(content) = std::fs::read_to_string(path_file) {
                let trimmed = content.trim();
                if !trimmed.is_empty() {
                    // SAFETY: invoked at process startup before host threads spawn.
                    unsafe { env::set_var("EVA_SETTINGS", trimmed) };
                    break;
                }
            }
        }
    }
}

struct CommonFlags {
    skin: Option<String>,
    variant: Option<String>,
    instance: Option<String>,
    rest: Vec<String>,
}

fn parse_common(args: &[String]) -> CommonFlags {
    let mut flags = CommonFlags {
        skin: None,
        variant: None,
        instance: None,
        rest: Vec::new(),
    };
    let mut i = 0;
    while i < args.len() {
        match args[i].as_str() {
            "--skin" if i + 1 < args.len() => {
                flags.skin = Some(args[i + 1].clone());
                i += 2;
            }
            "--variant" if i + 1 < args.len() => {
                flags.variant = Some(args[i + 1].clone());
                i += 2;
            }
            "--instance" | "-i" if i + 1 < args.len() => {
                flags.instance = Some(args[i + 1].clone());
                i += 2;
            }
            "--" => {
                flags.rest.extend_from_slice(&args[i + 1..]);
                break;
            }
            other => {
                flags.rest.push(other.to_owned());
                i += 1;
            }
        }
    }
    flags
}

fn extra_root_for(entry: &Path, root: &Path) -> Option<PathBuf> {
    let parent = entry.parent()?.parent()?;
    if parent != root && (parent.join("lib").is_dir() || parent.join("models").is_dir()) {
        Some(parent.to_path_buf())
    } else {
        None
    }
}

fn run_shell_entry(
    root: &Path,
    entry: PathBuf,
    flags: CommonFlags,
    started: Instant,
) -> Result<(), String> {
    seed_evaa_env();
    let ns = socket_namespace();
    let mut shell = Shell::new().namespace(ns);
    if let Some(custom) = extra_root_for(&entry, root) {
        shell = shell.lua_dir(custom);
    }
    shell = shell
        .lua_dir(root)
        .lua_dir(root.join("shell"))
        .lua_dir(root.join("apps"))
        .ui_file(entry)
        .args(flags.rest)
        .module("eva.native", |m| {
            native::register(root.to_path_buf(), started, m)
        });
    if let Some(inst) = flags.instance {
        shell = shell.instance(inst);
    }
    if let Some(skin) = flags.skin {
        shell = shell.skin(skin);
    }
    if let Some(variant) = flags.variant {
        shell = shell.variant(variant);
    }
    shell.run()
}

fn run_app(root: &Path, name: &str, flags: CommonFlags, started: Instant) -> Result<(), String> {
    seed_evaa_env();
    let direct = PathBuf::from(name);
    let entry = if direct.is_file() {
        direct
    } else {
        root.join("apps").join(name).join("app.lua")
    };
    if !entry.is_file() {
        if root.join("apps").join(name).join("page.lua").is_file() {
            let client = IpcClient::for_namespace(socket_namespace());
            let mut call_args = vec![Value::from(name.to_owned())];
            call_args.extend(flags.rest.into_iter().map(Value::from));
            let _ = client.call("tools", call_args)?;
            return Ok(());
        }
        let mut available = native::discover_apps(root);
        available.extend(native::discover_tool_pages(root));
        available.sort();
        return Err(format!(
            "unknown evaa app `{name}` (available: {})",
            available.join(", ")
        ));
    }
    if name == "screenshot" {
        let display = env::var("WAYLAND_DISPLAY").unwrap_or_else(|_| "wayland-0".to_owned());
        let default_inst = format!("{display}-screenshot");
        let mut shell_flags = flags;
        if shell_flags.instance.is_none() {
            shell_flags.instance = Some(default_inst);
        }
        if shell_flags.rest.is_empty() {
            shell_flags.rest = vec!["capture".to_owned(), "open".to_owned()];
        }
        return run_shell_entry(root, entry, shell_flags, started);
    }
    let mut app = App::new().namespace(socket_namespace());
    if let Some(custom) = extra_root_for(&entry, root) {
        app = app.lua_dir(custom);
    }
    app = app
        .lua_dir(root)
        .lua_dir(root.join("shell"))
        .lua_dir(root.join("apps"))
        .ui_file(entry)
        .args(flags.rest)
        .module("eva.native", |m| {
            native::register(root.to_path_buf(), started, m)
        });
    if let Some(skin) = flags.skin {
        app = app.skin(skin);
    }
    if let Some(variant) = flags.variant {
        app = app.variant(variant);
    }
    app.run()
}

/// A size given as `WIDTHxHEIGHT`.
fn parse_size(text: &str) -> Result<(u32, u32), String> {
    text.split_once('x')
        .and_then(|(w, h)| Some((w.parse().ok()?, h.parse().ok()?)))
        .ok_or_else(|| format!("--size {text} is not WIDTHxHEIGHT"))
}

fn run_check(root: &Path, args: &[String], started: Instant) -> Result<(), String> {
    let target = args.first().map(String::as_str).unwrap_or("shell");
    let path = resolve_target(root, target)?;
    let root_owned = root.to_path_buf();
    let mut opts = TestOptions::default();
    if let Some(custom) = extra_root_for(&path, root) {
        opts = opts.lua_dir(custom);
    }
    opts = opts
        .lua_dir(root)
        .lua_dir(root.join("shell"))
        .lua_dir(root.join("apps"))
        .module("eva.native", move |m| {
            native::register(root_owned, started, m)
        });
    opts.app_mode = target.starts_with("app:")
        || (target != "shell"
            && target != "lock"
            && target != "greet"
            && path.ends_with("app.lua"));

    let tail = args.get(1..).unwrap_or(&[]);
    let mut i = 0;
    while i < tail.len() {
        match tail[i].as_str() {
            "--skin" if i + 1 < tail.len() => {
                opts.skin = Some(tail[i + 1].clone());
                i += 2;
            }
            "--variant" if i + 1 < tail.len() => {
                opts.variant = Some(tail[i + 1].clone());
                i += 2;
            }
            "--no-dbus" => {
                opts.no_dbus = true;
                i += 1;
            }
            "--isolate" => {
                i += 1;
            }
            "--after" | "--settle" if i + 1 < tail.len() => {
                opts.settle_ms = tail[i + 1].parse().map_err(|_| "invalid settle duration")?;
                i += 2;
            }
            "--size" if i + 1 < tail.len() => {
                opts.size = parse_size(&tail[i + 1])?;
                i += 2;
            }
            "--ipc" if i + 1 < tail.len() => {
                let mut call = tail[i + 1].split_whitespace().map(str::to_owned);
                let verb = call.next().ok_or("--ipc wants a verb")?;
                opts = opts.call(verb, call.map(Value::from).collect());
                i += 2;
            }
            "--wait" if i + 1 < tail.len() => {
                let wait_ms: u64 = tail[i + 1].parse().map_err(|_| "invalid --wait")?;
                opts.settle_ms = opts.settle_ms.max(wait_ms);
                i += 2;
            }
            "--" => {
                opts.args.extend_from_slice(&tail[i + 1..]);
                break;
            }
            other => {
                opts.args.push(other.to_owned());
                i += 1;
            }
        }
    }

    let report = morf::testing::check_file(&path, opts);
    for (label, nodes) in report.surfaces.iter().zip(&report.nodes) {
        println!("surface {label} {nodes} nodes");
    }
    if report.is_ok() {
        println!(
            "ok: {} ({} surface(s): {})",
            path.display(),
            report.surfaces.len(),
            report.surfaces.join(", ")
        );
        Ok(())
    } else {
        for err in &report.errors {
            eprintln!("error: {err}");
        }
        Err(format!(
            "check failed with {} error(s)",
            report.errors.len()
        ))
    }
}

fn run_render(root: &Path, args: &[String], started: Instant) -> Result<(), String> {
    let target = args
        .first()
        .ok_or_else(|| "usage: evaa render <target> -o <file.png> [options]".to_owned())?;
    let path = resolve_target(root, target)?;
    let mut output = PathBuf::from("evaa-render.png");
    let mut surface: Option<String> = None;
    let root_owned = root.to_path_buf();
    let mut opts = TestOptions::default()
        .lua_dir(root)
        .lua_dir(root.join("shell"))
        .lua_dir(root.join("apps"))
        .module("eva.native", move |m| {
            native::register(root_owned, started, m)
        });
    opts.app_mode = target.starts_with("app:")
        || (target != "shell"
            && target != "lock"
            && target != "greet"
            && path.ends_with("app.lua"));

    let mut i = 1;
    while i < args.len() {
        match args[i].as_str() {
            "-o" | "--output" if i + 1 < args.len() => {
                output = PathBuf::from(&args[i + 1]);
                i += 2;
            }
            "--surface" if i + 1 < args.len() => {
                surface = Some(args[i + 1].clone());
                i += 2;
            }
            "--width" if i + 1 < args.len() => {
                opts.size.0 = args[i + 1].parse().map_err(|_| "invalid --width")?;
                i += 2;
            }
            "--height" if i + 1 < args.len() => {
                opts.size.1 = args[i + 1].parse().map_err(|_| "invalid --height")?;
                i += 2;
            }
            "--settle" if i + 1 < args.len() => {
                opts.settle_ms = args[i + 1].parse().map_err(|_| "invalid --settle")?;
                i += 2;
            }
            "--skin" if i + 1 < args.len() => {
                opts.skin = Some(args[i + 1].clone());
                i += 2;
            }
            "--variant" if i + 1 < args.len() => {
                opts.variant = Some(args[i + 1].clone());
                i += 2;
            }
            "--" => {
                opts.args.extend_from_slice(&args[i + 1..]);
                break;
            }
            other => {
                opts.args.push(other.to_owned());
                i += 1;
            }
        }
    }

    let report = morf::testing::render_file_png(&path, surface.as_deref(), &output, opts)?;
    println!(
        "rendered {} -> {} ({} surface(s))",
        path.display(),
        output.display(),
        report.surfaces.len()
    );
    Ok(())
}

fn run_test(root: &Path, args: &[String]) -> Result<(), String> {
    morf::testing::restore_ignored_signals();
    let mut opts = morf::testing::SpecOptions {
        no_dbus: true,
        lua_dirs: vec![root.to_path_buf(), root.join("shell"), root.join("apps")],
        ..morf::testing::SpecOptions::default()
    };
    let mut files = Vec::new();
    let mut i = 0;
    while i < args.len() {
        match args[i].as_str() {
            "--no-dbus" | "--isolate" => i += 1,
            "--filter" if i + 1 < args.len() => {
                opts.filter = Some(args[i + 1].clone());
                i += 2;
            }
            arg if arg.starts_with('-') => {
                return Err(format!("unknown option `{arg}` for `evaa test`"));
            }
            path => {
                files.push(PathBuf::from(path));
                i += 1;
            }
        }
    }
    if files.is_empty() {
        return Err("usage: evaa test [--no-dbus] [--filter TEXT] <spec.lua...>".to_owned());
    }
    let mut passed = 0usize;
    let mut failed = 0usize;
    let mut skipped = 0usize;
    println!("TAP version 13");
    let mut number = 0usize;
    for file in files {
        let report = morf::testing::run_lua_spec(&file, &opts)?;
        passed += report.passed;
        failed += report.failed;
        skipped += report.skipped;
        number += report.passed + report.failed + report.skipped;
        for failure in &report.failures {
            println!("not ok - {failure}");
        }
    }
    println!("1..{number}");
    println!("# {passed} passed, {failed} failed, {skipped} skipped");
    if failed == 0 {
        Ok(())
    } else {
        Err(format!("{failed} test(s) failed"))
    }
}

fn ipc_client(args: &[String]) -> (IpcClient, Vec<String>) {
    let mut client = IpcClient::for_namespace(socket_namespace());
    let mut rest = Vec::new();
    let mut i = 0;
    while i < args.len() {
        match args[i].as_str() {
            "-i" | "--instance" if i + 1 < args.len() => {
                client = client.instance(&args[i + 1]);
                i += 2;
            }
            "--lock" => {
                client = client.lock();
                i += 1;
            }
            other => {
                rest.push(other.to_owned());
                i += 1;
            }
        }
    }
    (client, rest)
}

fn write_lines(lines: &[String]) -> Result<(), String> {
    let mut out = std::io::stdout().lock();
    for line in lines {
        if let Err(err) = writeln!(out, "{line}") {
            if err.kind() == std::io::ErrorKind::BrokenPipe {
                return Ok(());
            }
            return Err(err.to_string());
        }
    }
    Ok(())
}

fn call_and_print(client: &IpcClient, verb: &str, args: &[String]) -> Result<(), String> {
    let call_args: Vec<Value> = args.iter().cloned().map(Value::from).collect();
    let results = client.call(verb, call_args)?;
    let json: Vec<serde_json::Value> = results
        .iter()
        .map(|v| {
            Json::<serde_json::Value>::from_value(v)
                .map(|j| j.0)
                .unwrap_or(serde_json::Value::Null)
        })
        .collect();
    let text = serde_json::to_string_pretty(&json).unwrap_or_else(|_| "[]".to_owned());
    let mut out = std::io::stdout().lock();
    if let Err(err) = writeln!(out, "{text}")
        && err.kind() != std::io::ErrorKind::BrokenPipe
    {
        return Err(err.to_string());
    }
    Ok(())
}

fn print_usage() {
    println!(
        "evaa {} (Evangelion-inspired desktop shell powered by Morf)\n\n\
         USAGE:\n  \
           evaa shell        [--skin ID] [--variant V] [--instance NAME]\n  \
           evaa lock         [--window] [--preview]\n  \
           evaa greet        [--preview]\n  \
           evaa app          <name> [--skin ID] [--variant V] [-- ARGS...]\n  \
           evaa apps\n  \
           evaa skins\n  \
           evaa status       [-i NAME]\n  \
           evaa doctor\n  \
           evaa ipc          [-i NAME] [--lock] <verb> [args...]\n  \
           evaa <verb>       [args...]   (shorthand for `evaa ipc <verb>`)\n  \
           evaa verbs        [-i NAME] [--lock]\n  \
           evaa info         [-i NAME] [--lock]\n  \
           evaa capabilities [-i NAME] [--lock]\n  \
           evaa bindings     [-i NAME] [--lock]\n  \
           evaa reload       [-i NAME]\n  \
           evaa list         [--all]\n  \
           evaa logs         [-i NAME] [--level error|warn|info|debug] [--tail N]\n  \
           evaa kill         [-i NAME] [--lock]\n  \
           evaa check        <shell|lock|greet|app:NAME|PATH> [--size WxH] [--ipc \"VERB ARGS\"] [--after MS]\n  \
           evaa render       <shell|lock|greet|app:NAME|PATH> -o <out.png> [--surface screen]\n  \
           evaa test         [--no-dbus] [--filter TEXT] <spec.lua...>",
        env!("CARGO_PKG_VERSION")
    );
}

fn run() -> Result<(), String> {
    let started = Instant::now();
    let root = resolve_root();
    let raw_args: Vec<String> = env::args().skip(1).collect();
    let mut leading_instance: Option<String> = None;
    let mut leading_lock = false;
    let mut idx = 0;
    while idx < raw_args.len() {
        match raw_args[idx].as_str() {
            "-i" | "--instance" if idx + 1 < raw_args.len() => {
                leading_instance = Some(raw_args[idx + 1].clone());
                idx += 2;
            }
            "--lock" => {
                leading_lock = true;
                idx += 1;
            }
            _ => break,
        }
    }
    let Some(cmd) = raw_args.get(idx).map(String::as_str) else {
        print_usage();
        return Ok(());
    };
    let mut tail_vec: Vec<String> = Vec::new();
    if let Some(ref inst) = leading_instance {
        tail_vec.push("-i".to_owned());
        tail_vec.push(inst.clone());
    }
    if leading_lock {
        tail_vec.push("--lock".to_owned());
    }
    tail_vec.extend_from_slice(&raw_args[idx + 1..]);
    let tail: &[String] = &tail_vec;
    let raw_tail: &[String] = &raw_args[idx + 1..];

    match cmd {
        "-h" | "--help" | "help" => {
            print_usage();
            Ok(())
        }
        "-V" | "--version" | "version" => {
            println!("evaa {}", env!("CARGO_PKG_VERSION"));
            Ok(())
        }
        "shell" => run_shell_entry(
            &root,
            root.join("shell/init.lua"),
            parse_common(tail),
            started,
        ),
        "lock" => {
            let mut flags = parse_common(tail);
            let mut operands = Vec::new();
            for item in flags.rest.drain(..) {
                match item.as_str() {
                    "--window" => operands.push("window".to_owned()),
                    "--preview" => operands.push("preview".to_owned()),
                    _ => operands.push(item),
                }
            }
            flags.rest = operands;
            run_shell_entry(&root, root.join("lock/init.lua"), flags, started)
        }
        "greet" => {
            let mut flags = parse_common(tail);
            let mut operands = Vec::new();
            for item in flags.rest.drain(..) {
                match item.as_str() {
                    "--preview" => operands.push("preview".to_owned()),
                    _ => operands.push(item),
                }
            }
            flags.rest = operands;
            run_shell_entry(&root, root.join("greet/init.lua"), flags, started)
        }
        "app" => {
            let name = raw_tail
                .first()
                .ok_or_else(|| "usage: evaa app <name> [-- ARGS...]".to_owned())?;
            let mut app_flags = parse_common(&raw_tail[1..]);
            if app_flags.instance.is_none() {
                app_flags.instance = leading_instance;
            }
            run_app(&root, name, app_flags, started)
        }
        "apps" => {
            let mut all = native::discover_apps(&root);
            all.extend(native::discover_tool_pages(&root));
            all.sort();
            write_lines(&all)
        }
        "skins" => write_lines(&native::discover_skins(&root)),
        "status" => run_status(&root, tail),
        "doctor" => run_doctor(&root),
        "ipc" => {
            let (client, rest) = ipc_client(tail);
            let head = rest
                .first()
                .ok_or_else(|| "usage: evaa ipc <verb> [args...]".to_owned())?;
            match head.as_str() {
                "verbs" => write_lines(&client.verbs()?),
                "call" => {
                    let verb = rest
                        .get(1)
                        .ok_or_else(|| "usage: evaa ipc call <verb> [args...]".to_owned())?;
                    call_and_print(&client, verb, &rest[2..])
                }
                verb => call_and_print(&client, verb, &rest[1..]),
            }
        }
        "verbs" => {
            let (client, _) = ipc_client(tail);
            write_lines(&client.verbs()?)
        }
        "capabilities" => {
            let (client, _) = ipc_client(tail);
            write_lines(&client.capabilities()?)
        }
        "bindings" => {
            let (client, _) = ipc_client(tail);
            write_lines(&client.bindings()?)
        }
        "reload" => {
            let (client, _) = ipc_client(tail);
            client.reload()
        }
        "info" => {
            let (client, _) = ipc_client(tail);
            let info = client.info()?;
            println!("pid:    {}", info.pid);
            println!("config: {}", info.config);
            println!("uptime: {}s", info.uptime_seconds);
            Ok(())
        }
        "list" => {
            let include_dead = raw_tail.iter().any(|a| a == "--all");
            let items = IpcClient::for_namespace(socket_namespace()).list(include_dead)?;
            for item in items {
                let state = if item.info.is_some() {
                    "alive"
                } else {
                    "stale"
                };
                let pid = item
                    .info
                    .as_ref()
                    .map_or("-".to_owned(), |i| i.pid.to_string());
                let cfg = item.info.as_ref().map_or("-", |i| i.config.as_str());
                println!("{}\t{}\tpid={}\t{}", item.name, state, pid, cfg);
            }
            Ok(())
        }
        "logs" => {
            let (client, rest) = ipc_client(tail);
            let mut min = LogLevel::Info;
            let mut limit: Option<usize> = None;
            let mut i = 0;
            while i < rest.len() {
                match rest[i].as_str() {
                    "--level" if i + 1 < rest.len() => {
                        min = match rest[i + 1].as_str() {
                            "error" => LogLevel::Error,
                            "warn" => LogLevel::Warn,
                            "info" => LogLevel::Info,
                            "debug" => LogLevel::Debug,
                            other => return Err(format!("unknown log level `{other}`")),
                        };
                        i += 2;
                    }
                    "--tail" if i + 1 < rest.len() => {
                        limit = Some(rest[i + 1].parse().map_err(|_| "invalid --tail")?);
                        i += 2;
                    }
                    _ => i += 1,
                }
            }
            let entries = client.logs(min)?;
            let start = limit.map_or(0, |n| entries.len().saturating_sub(n));
            for entry in &entries[start..] {
                println!("[{:?}] {}", entry.level, entry.message);
            }
            Ok(())
        }
        "kill" => {
            let (client, _) = ipc_client(tail);
            client.kill()
        }
        "check" => run_check(&root, raw_tail, started),
        "render" => run_render(&root, raw_tail, started),
        "test" => run_test(&root, raw_tail),
        other if other.ends_with(".lua") && Path::new(other).is_file() => {
            run_shell_entry(&root, PathBuf::from(other), parse_common(tail), started)
        }
        verb => {
            let (client, rest) = ipc_client(tail);
            call_and_print(&client, verb, &rest)
        }
    }
}

fn run_status(root: &Path, args: &[String]) -> Result<(), String> {
    let (client, _) = ipc_client(args);
    let skins = native::discover_skins(root);
    let apps = native::discover_apps(root);
    let pages = native::discover_tool_pages(root);
    println!("root:      {}", root.display());
    println!("namespace: {}", socket_namespace());
    println!("skins:     {} ({})", skins.len(), skins.join(", "));
    println!(
        "apps:      {} standalone, {} tool pages",
        apps.len(),
        pages.len()
    );
    match client.info() {
        Ok(info) => {
            let verbs = client.verbs().map(|v| v.len()).unwrap_or(0);
            println!(
                "shell:     running (pid={}, uptime={}s)",
                info.pid, info.uptime_seconds
            );
            println!("config:    {}", info.config);
            println!("verbs:     {verbs}");
            Ok(())
        }
        Err(err) => {
            println!("shell:     not running ({err})");
            Ok(())
        }
    }
}

fn run_doctor(root: &Path) -> Result<(), String> {
    let mut issues = 0usize;
    let check = |label: &str, ok: bool, detail: String, issues: &mut usize| {
        let mark = if ok { "ok" } else { "WARN" };
        if !ok {
            *issues += 1;
        }
        println!("[{mark:4}] {label:16} {detail}");
    };

    for (name, rel) in [
        ("shell entry", "shell/init.lua"),
        ("lock entry", "lock/init.lua"),
        ("greet entry", "greet/init.lua"),
    ] {
        let p = root.join(rel);
        check(name, p.is_file(), p.display().to_string(), &mut issues);
    }

    let skins = native::discover_skins(root);
    check(
        "skin extensions",
        !skins.is_empty(),
        format!("{} ({})", skins.len(), skins.join(", ")),
        &mut issues,
    );
    let apps = native::discover_apps(root);
    let pages = native::discover_tool_pages(root);
    check(
        "apps & tools",
        !apps.is_empty(),
        format!("{} apps, {} tool pages", apps.len(), pages.len()),
        &mut issues,
    );

    let fonts_dir = root.join("shell/fonts");
    check(
        "fonts dir",
        fonts_dir.is_dir(),
        fonts_dir.display().to_string(),
        &mut issues,
    );

    let runtime_dir = env::var_os("XDG_RUNTIME_DIR").map(PathBuf::from);
    let wl = env::var("WAYLAND_DISPLAY").ok();
    let wl_ok = matches!((&runtime_dir, &wl), (Some(dir), Some(disp)) if dir.join(disp).exists());
    check(
        "wayland socket",
        wl_ok,
        wl.unwrap_or_else(|| "WAYLAND_DISPLAY unset".to_owned()),
        &mut issues,
    );

    let cache_dir = env::var_os("XDG_CACHE_HOME")
        .map(PathBuf::from)
        .or_else(|| env::var_os("HOME").map(|h| PathBuf::from(h).join(".cache")))
        .map(|c| c.join("morf/pipeline_cache"));
    let cache_count = cache_dir
        .as_deref()
        .and_then(|d| std::fs::read_dir(d).ok())
        .map(|it| it.filter_map(Result::ok).count())
        .unwrap_or(0);
    check(
        "gpu cache",
        cache_count > 0,
        format!(
            "{} file(s) in {}",
            cache_count,
            cache_dir
                .as_deref()
                .map_or("-".to_owned(), |p| p.display().to_string())
        ),
        &mut issues,
    );

    let ns = socket_namespace();
    let live = IpcClient::for_namespace(&ns)
        .list(false)
        .unwrap_or_default();
    let live_names: Vec<String> = live
        .iter()
        .filter(|i| i.info.is_some())
        .map(|i| i.name.clone())
        .collect();
    check(
        "live evaa shells",
        !live_names.is_empty(),
        if live_names.is_empty() {
            format!("none (namespace `{ns}`)")
        } else {
            format!("{} (namespace `{ns}`)", live_names.join(", "))
        },
        &mut issues,
    );

    println!("\n{issues} warning(s)");
    Ok(())
}

fn main() -> ExitCode {
    match run() {
        Ok(()) => ExitCode::SUCCESS,
        Err(err) => {
            eprintln!("evaa: {err}");
            ExitCode::FAILURE
        }
    }
}
