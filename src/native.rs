//! Native Rust module exposed to Eva's Lua scripts via `require("eva.native")`.

use std::fs;
use std::path::{Path, PathBuf};
use std::time::Instant;

use morf::{Json, ModuleBuilder};

/// Lists app names that have an `app.lua` entry under `<root>/apps/`.
pub fn discover_apps(root: &Path) -> Vec<String> {
    let mut names = Vec::new();
    let Ok(entries) = fs::read_dir(root.join("apps")) else {
        return names;
    };
    for entry in entries.flatten() {
        let path = entry.path();
        if path.is_dir()
            && path.join("app.lua").is_file()
            && let Some(name) = path.file_name().and_then(|n| n.to_str())
        {
            names.push(name.to_owned());
        }
    }
    names.sort();
    names
}

/// Lists custom skin extension IDs under `<root>/skins/<id>/skin.lua`.
pub fn discover_skins(root: &Path) -> Vec<String> {
    let mut skins = Vec::new();
    let Ok(entries) = fs::read_dir(root.join("skins")) else {
        return skins;
    };
    for entry in entries.flatten() {
        let path = entry.path();
        if path.is_dir()
            && path.join("skin.lua").is_file()
            && let Some(name) = path.file_name().and_then(|n| n.to_str())
        {
            skins.push(name.to_owned());
        }
    }
    skins.sort();
    skins
}

/// Registers Eva's native Rust bindings into a Morf `ModuleBuilder`.
pub fn register(root: PathBuf, started: Instant, m: &mut ModuleBuilder) {
    let root_str = root.to_string_lossy().into_owned();
    let apps_root = root.clone();
    let skins_root = root;

    m.fn0("version", || env!("CARGO_PKG_VERSION").to_owned());
    m.fn0("root", move || root_str.clone());
    m.fn0("uptime_ms", move || started.elapsed().as_millis() as i64);
    m.fn0("hostname", || {
        std::env::var("HOSTNAME")
            .ok()
            .filter(|v| !v.is_empty())
            .or_else(|| {
                fs::read_to_string("/etc/hostname")
                    .ok()
                    .map(|s| s.trim().to_owned())
            })
            .unwrap_or_else(|| "eva".to_owned())
    });
    m.fn0("apps", move || Json(discover_apps(&apps_root)));
    m.fn0("skins", move || Json(discover_skins(&skins_root)));
}
