# Shift Hover

A plugin for the [Tern](https://github.com/stencil-hq/tern) terminal, macOS only.

With Settings > General > Focus follows mouse on, hold Shift while moving the
mouse to cross other panes without focusing them. The Files pane then stays on
the folder of the block you were working in. Let go of Shift and hovering
focuses panes again.

Press Shift before the mouse leaves the pane: the plugin needs a moment (about
25 ms) to notice.

## Install

```sh
tern plugin install https://github.com/phfr/tern-shift-hover.git
```

If a copy is already installed, add `--force` to replace it.

To remove the plugin:

```sh
tern plugin remove shift-hover
```

## How it works

Tern doesn't tell plugins which modifier keys are held, so each window runs a
small script (`watch.js`) that checks the Shift key 40 times a second. It reads
no other key and needs no macOS permission. When the mouse moves with Shift held
and Tern in front, the plugin turns Focus follows mouse off, and back on at
release. Typing capitals changes nothing while the mouse is still.

Each pause saves Tern's settings twice. If Tern crashes during one, the plugin
turns the setting back on at the next start.

## Tests

```sh
tests/run.sh
```

This needs `tern`, `jq`, and `node` or `bun`. It uses a simulated window and
leaves your running Tern and its settings alone.
