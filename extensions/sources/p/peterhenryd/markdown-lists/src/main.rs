//! Markdown Lists: pressing Enter on a list item in a Markdown file starts
//! the next one, with the same bullet, the next number, or an empty to-do
//! box. Pressing it on an empty item ends the list instead.
//!
//! ```markdown
//! - milk          1. preheat        - [x] write it
//! - |             2. |              - [ ] |
//! ```

use std::cmp::Reverse;

use openedit_std::prelude::*;

/// The files it works in, by their endings.
const MARKDOWN: [&str; 3] = [".md", ".markdown", ".mdown"];

fn main() {
    hooks::on_edit(|edit, doc| {
        if edit.cause != Cause::Command(Command::Newline) {
            return;
        }
        let markdown = doc.path().is_some_and(|path| {
            let path = path.to_lowercase();
            MARKDOWN.iter().any(|ending| path.ends_with(ending))
        });
        if !markdown {
            return;
        }
        let mut replies: Vec<(Range, String)> = edit
            .changes
            .iter()
            .filter_map(|change| reply(doc, change))
            .collect();
        // From the end back, so each leaves the places before it where
        // they were.
        replies.sort_by_key(|(range, _)| Reverse((range.start.line, range.start.column)));
        for (range, text) in replies {
            doc.replace(range, text);
        }
    });
}

/// What to do about one line broken by Enter: start the next item on the
/// new line, or end the list.
///
/// Each change is in the text as the changes before it left it, and those
/// are all earlier in it: so the line it broke is where it is now, with the
/// new line after it. Its caret is after the new line's indent, which the
/// editor copied from the item's, so inserting there leaves it after
/// what's inserted.
fn reply(doc: &Document, change: &Replaced) -> Option<(Range, String)> {
    if !change.text.starts_with(['\n', '\r']) {
        return None;
    }
    let line = change.range.start.line;
    let item = doc.line(line)?;
    let new = doc.line(line + 1)?;
    let Item { indent, next, text } = Item::parse(&item)?;
    if !new.starts_with(indent) {
        return None;
    }
    if !text.trim().is_empty() {
        let at = Position::new(line + 1, indent.len() as u32);
        return Some((Range::at(at), next));
    }
    // An empty item, with nothing moved down after it: the list is over.
    // Its marker goes, and the new line with it.
    if !new.trim().is_empty() {
        return None;
    }
    let range = Range::new(
        Position::new(line, 0),
        Position::new(line + 1, new.len() as u32),
    );
    Some((range, String::new()))
}

/// A list item, as the line it's on reads.
#[derive(Debug, PartialEq, Eq)]
struct Item<'a> {
    indent: &'a str,
    /// The marker the next item starts with.
    next: String,
    /// What's after the marker.
    text: &'a str,
}

impl<'a> Item<'a> {
    /// The item on `line`, if it's one: `- `, `* ` or `+ `, or a number
    /// and `. ` or `) `, then maybe a to-do box.
    fn parse(line: &'a str) -> Option<Self> {
        let rest = line.trim_start_matches([' ', '\t']);
        let indent = &line[..line.len() - rest.len()];
        let (mut next, mut rest) = if let Some(text) = ["- ", "* ", "+ "]
            .iter()
            .find_map(|bullet| rest.strip_prefix(bullet).map(|text| (*bullet, text)))
        {
            (text.0.to_owned(), text.1)
        } else {
            let digits = rest.len() - rest.trim_start_matches(|c: char| c.is_ascii_digit()).len();
            // As CommonMark has it: at most nine digits.
            if !(1..=9).contains(&digits) {
                return None;
            }
            let number: u64 = rest[..digits].parse().ok()?;
            let after = &rest[digits..];
            let separator = [". ", ") "].into_iter().find(|s| after.starts_with(s))?;
            (
                format!("{}{separator}", number + 1),
                &after[separator.len()..],
            )
        };
        if let Some(text) = ["[ ] ", "[x] ", "[X] "]
            .iter()
            .find_map(|box_| rest.strip_prefix(box_))
        {
            next.push_str("[ ] ");
            rest = text;
        }
        Some(Self {
            indent,
            next,
            text: rest,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn item<'a>(indent: &'a str, next: &str, text: &'a str) -> Option<Item<'a>> {
        Some(Item {
            indent,
            next: next.to_owned(),
            text,
        })
    }

    #[test]
    fn items_are_read_with_what_comes_next() {
        assert_eq!(Item::parse("- milk"), item("", "- ", "milk"));
        assert_eq!(Item::parse("  * eggs"), item("  ", "* ", "eggs"));
        assert_eq!(Item::parse("\t+ "), item("\t", "+ ", ""));
        assert_eq!(Item::parse("9. preheat"), item("", "10. ", "preheat"));
        assert_eq!(Item::parse("1) one"), item("", "2) ", "one"));
        assert_eq!(
            Item::parse("- [x] write it"),
            item("", "- [ ] ", "write it")
        );
        assert_eq!(Item::parse("3. [ ] "), item("", "4. [ ] ", ""));
    }

    #[test]
    fn other_lines_arent_items() {
        for line in ["", "milk", "-milk", "1.5 cups", "1234567890. x", "**bold**"] {
            assert_eq!(Item::parse(line), None, "{line:?}");
        }
    }
}
