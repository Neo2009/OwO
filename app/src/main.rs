extern "C" { fn run_viewer(icon: *const u8, length: usize, dark: *const u8, dark_length: usize, glow: *const u8, glow_length: usize); }
fn main() {
    // Craft Anything can launch this executable without the macOS bundle.
    let icon = include_bytes!("../Icons/OwO.icns");
    let dark = include_bytes!("../Icons/OwO-dark.png");
    let glow = include_bytes!("../Icons/WelcomeGlow.png");
    unsafe { run_viewer(icon.as_ptr(), icon.len(), dark.as_ptr(), dark.len(), glow.as_ptr(), glow.len()) }
}
#[no_mangle]
pub extern "C" fn browse(i:i64,n:i64,step:i64,wrap:bool)->i64{
 if n<2{return i}
 if wrap{(i+step).rem_euclid(n)}else{(i+step).clamp(0,n-1)}
}
#[no_mangle]
pub extern "C" fn zoom(z:f64,up:bool,fine:bool)->f64{
 let list=if fine {FINE}else{NORMAL};
 if up {list.iter().copied().find(|x|*x>z)}else{list.iter().copied().rev().find(|x|*x<z)}.unwrap_or(z)
}
#[test] fn controls(){assert_eq!(browse(0,3,-1,true),2);assert_eq!(browse(1,4,100,false),3);assert_eq!(zoom(100.,true,false),150.);assert_eq!(zoom(100.,false,true),90.);}
const NORMAL: &[f64] = &[3.125, 4.5, 6.25, 9.0, 12.5, 18.0, 25.0, 35.0, 50.0, 70.0, 100.0, 150.0, 200.0, 300.0, 400.0, 600.0, 800.0, 1200.0, 1600.0, 2400.0, 3200.0];
const FINE: &[f64] = &[3.125, 3.25, 3.5, 4.0, 4.5, 5.0, 5.5, 6.25, 7.0, 7.5, 8.0, 9.0, 10.0, 11.0, 12.5, 13.5, 15.0, 16.0, 18.0, 20.0, 22.0, 25.0, 27.0, 30.0, 33.0, 35.0, 40.0, 45.0, 50.0, 55.0, 60.0, 65.0, 70.0, 80.0, 90.0, 100.0, 110.0, 120.0, 135.0, 150.0, 165.0, 180.0, 200.0, 225.0, 250.0, 275.0, 300.0, 325.0, 350.0, 400.0, 450.0, 500.0, 550.0, 600.0, 650.0, 700.0, 800.0, 900.0, 1000.0, 1100.0, 1200.0, 1300.0, 1400.0, 1600.0, 1800.0, 2000.0, 2200.0, 2400.0, 2600.0, 2800.0, 3200.0];
