/// Version of the Maeve core, reported at startup for diagnostics.
pub fn core_version() -> &'static str {
    env!("CARGO_PKG_VERSION")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn matches_cargo_pkg_version() {
        assert_eq!(core_version(), env!("CARGO_PKG_VERSION"));
    }

    #[test]
    fn is_non_empty() {
        assert!(!core_version().is_empty());
    }

    #[test]
    fn has_three_numeric_components() {
        let parts: Vec<&str> = core_version().split('.').collect();
        assert_eq!(parts.len(), 3);
        for part in parts {
            part.parse::<u64>()
                .expect("each version component should parse as a u64");
        }
    }
}
