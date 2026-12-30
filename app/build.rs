use std::{env,process::Command};
fn main(){
 println!("cargo:rerun-if-changed=src/Viewer.swift");
 let obj=format!("{}/Viewer.o",env::var("OUT_DIR").unwrap());
 assert!(Command::new("xcrun").args(["swiftc","-O","-parse-as-library","-emit-object","src/Viewer.swift","-o",&obj,"-target","arm64-apple-macosx14.0","-module-cache-path","target/cache"]).status().unwrap().success());
 println!("cargo:rustc-link-arg={obj}");
 let compiler=String::from_utf8(Command::new("xcrun").args(["-f","swiftc"]).output().unwrap().stdout).unwrap();
 println!("cargo:rustc-link-search={}/../lib/swift/macosx",std::path::Path::new(compiler.trim()).parent().unwrap().display());
 println!("cargo:rustc-link-search=/usr/lib/swift");
 println!("cargo:rustc-link-arg=-Wl,-rpath,/usr/lib/swift");
}
