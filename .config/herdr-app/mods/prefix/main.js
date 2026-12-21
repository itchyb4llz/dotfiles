// tmux-style prefix, mirroring the herdr TUI's [keys] in ~/.config/herdr/config.toml.
// alt-f (keys.json: "mod.open:prefix") opens this popup; the next key runs its
// action and closes it. Esc, or a key with no action, just closes it.

import { View, div } from "gpui-kit";
import { v_flex, h_flex } from "gpui-base";
import { run, props, closeOverlay, theme, focused, panes, terminals, spaces, exec, hc, notify } from "herdr";

// prefix+f, the GUI's herdr-watch (~/.dotfiles/.local/bin/herdr-watch): toggle an nvim "watch" pane
// left of the focused one, at the repo's root, showing every file the agents are changing.
// Inside an interactive fish (-C runs it first), so quitting nvim leaves a shell, not a closed pane.
const WATCH_ARGV = ["fish", "-C", `nvim -c 'lua require("config.watch").start()'`];
const isWatch = (t) => t?.labels?.["herdr.watch"] === "1" || (Array.isArray(t?.argv) && t.argv.some((a) => String(a).includes("config.watch")));
const fail = (body) => notify({ title: "herdr-watch", body, level: "error" });

async function toggleWatch() {
  const f = focused();
  const src = f?.pane;
  if (!src) return fail("no current pane");

  // Already open in this tab? Then this is the close half of the toggle.
  const byAddress = new Map(terminals().map((t) => [t.address, t]));
  const labelled = await hc(["ls", "--json", "--label", "herdr.watch=1"])
    .then((r) => new Set((JSON.parse(r.stdout).terminals ?? []).map((t) => t.address)))
    .catch(() => new Set());
  const open = panes().find((p) => p.tab === f.tab && p.terminal && (labelled.has(p.terminal) || isWatch(byAddress.get(p.terminal))));
  if (open) return run("pane.close", { pane: open.pane });

  const machine = spaces().find((s) => s.id === f.space)?.machine ?? null;
  const cwd = panes().find((p) => p.pane === src)?.cwd ?? f.cwd;
  if (!cwd) return fail("no folder for this pane");
  const git = await exec("git", ["-C", cwd, "rev-parse", "--show-toplevel"], { on: machine }).catch(() => null);
  const repo = git?.code === 0 ? git.stdout.trim() : null;
  if (!repo) return fail(`not a git repo: ${cwd}`);

  // Splits only go right or down: open it right, then swap it to the left of the
  // agent and give the keyboard back to the agent pane, where you're typing.
  const before = new Set(panes().map((p) => p.pane));
  run("terminal.open", { argv: WATCH_ARGV, folder: repo, place: "right", name: "watch" });
  const made = panes().find((p) => p.tab === f.tab && !before.has(p.pane));
  if (!made) return;
  run("pane.swap", { pane: made.pane, target: src });
  run("pane.focus", { pane: src });
  if (made.terminal && !machine) hc(["label", made.terminal, "herdr.watch=1"]).catch(() => {});
}

// [keystroke, label, action]. Shifted letters are listed both ways because
// GPUI may report them as "shift-c" or "C" depending on the layout.
const KEYS = [
  ["?", "keys help", () => run("app.help")],
  ["h", "split down", () => run("pane.split", { direction: "down" })],
  ["v", "split right", () => run("pane.split", { direction: "right" })],
  ["x", "close pane", () => run("pane.close")],
  ["ctrl-m", "zoom pane", () => run("pane.zoom")],
  ["c", "new tab", () => run("tab.new")],
  ["r", "rename tab", () => run("tab.rename")],
  ["k", "close tab", () => run("tab.close", { confirmed: true })],
  ["p", "previous tab", () => run("tab.prev")],
  ["n", "next tab", () => run("tab.next")],
  ["1..9", "go to tab", null],
  ["shift-c", "new space", () => run("space.new")],
  ["shift-r", "rename space", () => run("space.rename")],
  ["shift-k", "close space", () => run("space.close", { confirmed: true })],
  ["shift-p", "previous space", () => run("space.prev")],
  ["shift-n", "next space", () => run("space.next")],
  ["f", "toggle nvim watch", toggleWatch],
  ["a", "picker (agents first)", () => run("mod.open", { name: "picker" })],
  ["w", "spaces mode (j/k, J/K move)", "navigate"],
];

// prefix+w: the TUI's workspace_picker / navigate mode. The popup stays open and
// lists the spaces; j/k (or up/down) walk them, J/K move the shown space down/up,
// h/l (or left/right) move pane focus, 1..9 jump to a space. Enter or Esc leaves.
// space.move stays inside a machine's block, so moves only swap with a neighbour
// on the same machine.
function moveSpace(by) {
  const all = spaces();
  const cur = all.find((s) => s.active);
  if (!cur) return;
  const same = all.filter((s) => s.machine === cur.machine);
  const at = same.findIndex((s) => s.id === cur.id);
  const to = same[at + by];
  if (to) run("space.move", { id: cur.id, index: to.index });
}

const NAV = new Map([
  ["j", () => run("space.next")],
  ["down", () => run("space.next")],
  ["k", () => run("space.prev")],
  ["up", () => run("space.prev")],
  ["shift-j", () => moveSpace(1)],
  ["J", () => moveSpace(1)],
  ["shift-down", () => moveSpace(1)],
  ["shift-k", () => moveSpace(-1)],
  ["K", () => moveSpace(-1)],
  ["shift-up", () => moveSpace(-1)],
  ["h", () => run("pane.go", { direction: "left" })],
  ["left", () => run("pane.go", { direction: "left" })],
  ["l", () => run("pane.go", { direction: "right" })],
  ["right", () => run("pane.go", { direction: "right" })],
]);
for (let i = 1; i <= 9; i++) NAV.set(String(i), () => run("space.select", { index: i }));

const ACTIONS = new Map();
for (const [k, , fn] of KEYS) {
  if (typeof fn !== "function") continue;
  ACTIONS.set(k, fn);
  const m = /^shift-([a-z])$/.exec(k);
  if (m) ACTIONS.set(m[1].toUpperCase(), fn);
}
ACTIONS.set("shift-/", ACTIONS.get("?"));
ACTIONS.set("shift-?", ACTIONS.get("?"));
for (let i = 1; i <= 9; i++) ACTIONS.set(String(i), () => run("tab.select", { index: i }));

export default class Prefix extends View {
  init(_props, cx) {
    this.handle = cx.focus_handle();
    this.handle.focus();
    this.mode = "prefix";
  }

  render(_cx) {
    const t = theme();
    const close = () => { const id = props()?.overlay; if (id) closeOverlay(id); };
    return v_flex()
      .id("prefix")
      .track_focus(this.handle)
      .on_key_down((e, cx) => {
        // Bare modifier presses (holding shift/ctrl) aren't the key yet.
        if (["shift", "control", "ctrl", "alt", "cmd", "super", "platform", "function"].includes(e.key)) return;
        cx.stop_propagation();
        if (this.mode === "navigate") {
          if (["escape", "enter", "q"].includes(e.keystroke)) return close();
          const fn = NAV.get(e.keystroke) ?? (e.key_char && NAV.get(e.key_char));
          try { fn?.(); } catch (err) { fail(String(err)); }
          return cx.notify();
        }
        if (e.keystroke === "w") { this.mode = "navigate"; return cx.notify(); }
        const fn = ACTIONS.get(e.keystroke) ?? (e.key_char && ACTIONS.get(e.key_char));
        Promise.resolve(fn ? fn() : null).catch((err) => fail(String(err))).finally(close);
      })
      .size_full()
      .p(16)
      .gap(6)
      .rounded(8)
      .bg(t.popover)
      .text_size(13)
      .when(this.mode === "navigate", (el) => el.children(this.renderNavigate(t)))
      .when(this.mode !== "navigate", (el) => el.child(h_flex().justify_between().child(div().font_semibold().text_color(t.foreground).child("alt-f …")).child(div().text_size(11).text_color(t.dim).child("Esc")))
      .children(
        KEYS.map(([k, label]) =>
          h_flex().gap(12).child(div().w(72).text_color(t.accent).child(k)).child(div().text_color(t.muted).child(label)),
        ),
      ));
  }

  renderNavigate(t) {
    const header = h_flex()
      .justify_between()
      .child(div().font_semibold().text_color(t.foreground).child("spaces"))
      .child(div().text_size(11).text_color(t.dim).child("j/k go · J/K move · h/l pane · Esc"));
    const rows = spaces().map((s) =>
      h_flex()
        .gap(12)
        .px(6)
        .rounded(4)
        .when(s.active, (el) => el.bg(t.accent))
        .child(div().w(20).text_color(s.active ? t.accent_foreground : t.dim).child(String(s.index)))
        .child(div().text_color(s.active ? t.accent_foreground : t.muted).child(s.machine ? `${s.machine}: ${s.name}` : s.name)),
    );
    return [header, ...rows];
  }
}
