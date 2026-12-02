# AlignGroups

Align columns inside a Vim visual range by **non-empty groups** (`[...]` groups or non-space runs), so that ragged rows line up cleanly.

## Usage

Select the lines in visual mode, then:

```vim
:'<,'>AlignGroups
```

Optional arguments:

| Argument | Meaning |
|---|---|
| `$` / `eof` | Extend the range to end of file (`line('.')` → `line('$')`) |
| `f<char>` | Front char to align (e.g. `f#` for comment marks) |
| `b<char>` | Back char to align |

Example:

```vim
:%AlignGroups f#
```

## Install

Copy `align-groups.vim` into your plugin directory, or source it:

```vim
:source /path/to/align-groups.vim
```

## License

MIT — see [LICENSE](LICENSE).
