//! Embeds runtime library paths from the build environment into the ELF
//! `RUNPATH` so the compiled `evaa` binary resolves Wayland, xkbcommon,
//! Vulkan, PipeWire, and PAM libraries without requiring `LD_LIBRARY_PATH`.

use std::env;
use std::path::Path;

fn main() {
    println!("cargo:rerun-if-changed=build.rs");
    println!("cargo:rerun-if-env-changed=LD_LIBRARY_PATH");
    println!("cargo:rerun-if-env-changed=EVAA_RPATH");

    let mut seen = Vec::new();
    for var in ["EVAA_RPATH", "LD_LIBRARY_PATH"] {
        let Some(raw) = env::var_os(var) else {
            continue;
        };
        for dir in env::split_paths(&raw) {
            if dir.is_dir() && !seen.contains(&dir) && Path::new(&dir).is_absolute() {
                println!("cargo:rustc-link-arg=-Wl,-rpath,{}", dir.display());
                seen.push(dir);
            }
        }
    }
}
