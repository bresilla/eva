//! Headless integration tests verifying Eva's shell, lock, greeter, and skin
//! extensions through the embedded `morf` Rust library.

use std::path::PathBuf;
use std::sync::Mutex;

use morf::testing::TestOptions;
use morf::{FromValue, Shell};

static TEST_LOCK: Mutex<()> = Mutex::new(());

fn eva_root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR"))
}

#[test]
fn eva_shell_lock_and_greet_pass_headless_check() {
    let _guard = TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let root = eva_root();

    let mut shell_opts = TestOptions::default()
        .lua_dir(&root)
        .lua_dir(root.join("shell"));
    shell_opts.size = (1280, 720);
    let shell_report = morf::testing::check_file(root.join("shell/init.lua"), shell_opts);
    assert!(
        shell_report.is_ok(),
        "shell errors: {:?}",
        shell_report.errors
    );

    let mut lock_opts = TestOptions::default().lua_dir(&root);
    lock_opts.size = (1280, 720);
    lock_opts.args = vec!["window".to_owned(), "preview".to_owned()];
    let lock_report = morf::testing::check_file(root.join("lock/init.lua"), lock_opts);
    assert!(lock_report.is_ok(), "lock errors: {:?}", lock_report.errors);

    let mut greet_opts = TestOptions::default().lua_dir(&root);
    greet_opts.size = (1280, 720);
    greet_opts.args = vec!["preview".to_owned()];
    let greet_report = morf::testing::check_file(root.join("greet/init.lua"), greet_opts);
    assert!(
        greet_report.is_ok(),
        "greet errors: {:?}",
        greet_report.errors
    );
}

#[test]
fn eva_skin_extension_and_computed_work_via_morf_shell() {
    let _guard = TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let root = eva_root();

    let ui = r#"
        local morf = require("morf")
        local ui = require("morf.ui")
        local app = require("lib.kit.app")
        app.kit()
        local skin = require("lib.kit.skin")
        local base = morf.signal("eva.test.base", 10)
        local doubled = morf.computed("eva.test.doubled", function()
            return base:get() * 2
        end)

        morf.ipc.probe = function()
            base:set(21)
            return skin.current()
        end
        morf.ipc.val = function()
            return doubled:get()
        end

        return ui.Rect { width = 200, height = 100 }
    "#;

    let mut shell = Shell::new()
        .namespace("eva-test")
        .lua_dir(&root)
        .skin("eva_tsugumori")
        .variant("dark")
        .ui_source(ui)
        .run_headless(200, 100)
        .expect("eva skin extension headless load failed");

    let skin_id = shell.call_ipc("probe", &[]).expect("probe failed");
    assert_eq!(String::from_value(&skin_id[0]).unwrap(), "eva_tsugumori");
    let doubled = shell.call_ipc("val", &[]).expect("val failed");
    assert_eq!(i64::from_value(&doubled[0]).unwrap(), 42);
    assert!(shell.errors().is_empty(), "errors: {:?}", shell.errors());
}
