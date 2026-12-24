//! Emacs Keys: ⌃A, ⌃E, ⌃K and the rest, which every Mac text field has.
//! It's all declared in `config.toml`.

use openedit_std::config;

fn main() -> Result<(), config::Error> {
    config::apply(include_str!("../config.toml"))
}
