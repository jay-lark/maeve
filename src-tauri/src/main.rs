fn main() {
    println!("{}", maeve_core::core_version());

    tauri::Builder::default()
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
