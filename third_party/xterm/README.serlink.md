This is a local copy of `xterm` 4.0.0 with Serlink-specific rendering and
terminal compatibility patches.

Current patches:

- Use the same Material and Cupertino packages as the app so the terminal
  selection toolbar uses the app's theme and localization delegates.

- Pass each cell's code point to `TerminalStyle.toTextStyle` so Serlink can use
  the bundled Nerd Font for icons while measuring and painting ordinary text
  in the user's selected font. This also handles non-Nerd fonts with conflicting
  private-use glyphs, where ordinary missing-glyph fallback would not activate.

- Release highlight anchors on disposal and support batched selection/highlight
  changes, including linear-time removal of a group of search highlights.

- Paint terminal line backgrounds before foreground glyphs. This prevents
  adjacent colored cells from shaving Nerd Font and Powerline glyph overhangs.
- Pass the Flutter view id to text input configuration so terminal text input
  works on Flutter 3.44+ Windows, and disable iOS smart dashes and smart quotes
  so standard text keyboards do not rewrite shell flags or quotes.
- Route software keyboard Return actions (`TextInputAction.newline` and submit
  actions) and standalone newline insertions through `TerminalKey.enter`
  (`\r`, or `\r\n` in line-feed mode), deduplicating iOS's paired
  `performAction(newline)` and `'\n'` editing update so full-screen raw-mode
  TUIs respond to Enter.
- Keep IME/composing text diffs stable when platforms report cumulative editing
  values after a committed composing character.
- Keep scroll-region buffer lines attached when scroll-up/scroll-down moves
  rows inside `IndexAwareCircularBuffer`.
- Reply to CPR cursor position queries with 1-indexed VT coordinates and support
  CHT/CBT cursor tab CSI sequences used by ncurses applications.
- Consume unsupported DCS/APC/PM/SOS strings through their terminator, including
  across SSH chunks, so capability probes never become visible TUI text.
- Parse OSC incrementally across chunks and discard oversized sequences.
  Serlink offers nonempty OSC 52 text for approval in the active workspace
  session. Clipboard queries and clear requests are ignored.
- Preserve omitted CSI parameters, apply cursor-position defaults, and restore
  saved cursor attributes when returning from the 1049 alternate screen.
- Reserve bare Ctrl+A/C/F/V for remote applications on Windows/Linux; local
  copy, paste, select-all and search use Ctrl+Shift chords. Apple keeps Cmd chords.
- Ignore keyboard visibility metric callbacks after `TerminalView` disposal.
- Detect ZMODEM handshakes across SSH chunks and ignore pending file selection
  and transfer callbacks after the terminal closes.
- Allow touch-first clients to defer keyboard activation until a tap completes,
  so long presses, text selection, and scroll gestures do not summon the IME.
- Show draggable selection handles and a localized Copy menu after a touch
  long press, double tap, or pointer/stylus drag on iOS, rendered through the
  enclosing `Overlay` with global toolbar anchors and keyboard inset avoidance
  so viewport clipping and safe-area padding do not block menu hits. Selection
  gestures leave keyboard input and terminal mouse reporting to single taps,
  select visible glyphs under the cursor or on punctuation runs, extend cleanly
  across whitespace during long-press drags, support handle crossing, and keep
  both cells of double-width glyphs together.
- Copy the displayed cell range, including cursor-positioned gaps in text.
  Keep the selection if the clipboard write fails, dismiss menus on hidden
  panes, and invalidate old anchors when switching terminal buffers.
- On touch devices, long-press a prompt or blank space to offer Paste even
  when the program hides its cursor. Selections also offer Copy. Paste targets
  the shell input and is hidden if the cursor moves.
- On desktop, only offer a local right-click action if the remote application
  and secondary tap callbacks consume neither press nor release. A client can
  replace direct paste with a menu, cancel the click, or disable the keyboard
  paste shortcut independently. Menu actions are dropped if the terminal or
  selection controller changes. All paste gestures share the same action.
- Encode mouse wheel buttons using standard VT/SGR IDs (64–67) without the
  Shift bit, fix normal-mode row coordinates, honor the last selected mouse protocol
  and encoding, ignore resets of inactive modes, and only attach alternate-buffer `InfiniteScrollView`
  when mouse wheel reporting or `simulateScroll` is active (using local pointer
  positions and floor-based line offsets).
- Add a single-flight `onPaste` hook in `TerminalActions` / `TerminalView` so
  concurrent paste triggers do not queue duplicate clipboard reads.
