import { DynamicBorder } from "@earendil-works/pi-coding-agent";
import {
  Container,
  Input,
  Key,
  fuzzyFilter,
  matchesKey,
  truncateToWidth,
} from "@earendil-works/pi-tui";
import {
  buildImplementationPrompt,
  discoverPlans,
  expandHome,
} from "./plans.js";

const DEFAULT_PLANS_ROOT = "~/projects/plans";
const MAX_VISIBLE = 14;

function statusMarker(plan) {
  return plan.completed ? "✓" : "○";
}

class PlanPicker {
  constructor(plans, initialQuery, theme, done, requestRender) {
    this.plans = plans;
    this.filtered = plans;
    this.selectedIndex = 0;
    this.theme = theme;
    this.done = done;
    this.requestRender = requestRender;
    this.input = new Input({
      prompt: "› ",
      placeholder: "Search plans by title, path, or status",
      placeholderStyle: (text) => theme.fg("dim", text),
    });
    this.input.focused = true;
    if (initialQuery) this.input.setValue(initialQuery);
    this.applyFilter();
  }

  get focused() {
    return this.input.focused;
  }

  set focused(value) {
    this.input.focused = value;
  }

  applyFilter() {
    const query = this.input.getValue().trim();
    this.filtered = query
      ? fuzzyFilter(
          this.plans,
          query,
          (plan) => `${plan.title} ${plan.relativePath} ${plan.status}`,
        )
      : this.plans;
    this.selectedIndex = 0;
  }

  visibleRange() {
    const start = Math.max(
      0,
      Math.min(
        this.selectedIndex - Math.floor(MAX_VISIBLE / 2),
        this.filtered.length - MAX_VISIBLE,
      ),
    );
    return { start, end: Math.min(start + MAX_VISIBLE, this.filtered.length) };
  }

  render(width) {
    const lines = [
      this.theme.fg("accent", this.theme.bold("Select implementation plan")),
      this.theme.fg("muted", "Enter creates a fresh session and starts implementation"),
      "",
      ...this.input.render(width),
      "",
    ];

    if (this.filtered.length === 0) {
      lines.push(this.theme.fg("warning", "  No matching plans"));
    } else {
      const { start, end } = this.visibleRange();
      for (let index = start; index < end; index += 1) {
        const plan = this.filtered[index];
        const selected = index === this.selectedIndex;
        const prefix = selected ? "→ " : "  ";
        const primary = `${statusMarker(plan)} ${plan.title}`;
        const description = `${plan.relativePath} · ${plan.status}`;
        const available = Math.max(10, width - primary.length - prefix.length - 3);
        const line = `${prefix}${primary}  ${truncateToWidth(description, available, "…")}`;
        lines.push(
          selected
            ? this.theme.fg("accent", this.theme.bold(truncateToWidth(line, width)))
            : truncateToWidth(
                `${prefix}${primary}${this.theme.fg("dim", `  ${description}`)}`,
                width,
              ),
        );
      }
      if (this.filtered.length > MAX_VISIBLE) {
        lines.push(
          this.theme.fg(
            "dim",
            `  ${this.selectedIndex + 1}/${this.filtered.length}`,
          ),
        );
      }
    }

    lines.push(
      "",
      this.theme.fg("dim", "Type to search · ↑/↓ navigate · Enter select · Esc cancel"),
    );
    return lines;
  }

  invalidate() {
    this.input.invalidate();
  }

  handleInput(data) {
    if (matchesKey(data, Key.escape) || matchesKey(data, "ctrl+c")) {
      this.done(null);
      return;
    }
    if (matchesKey(data, Key.up) || matchesKey(data, "ctrl+p")) {
      if (this.filtered.length) {
        this.selectedIndex =
          this.selectedIndex === 0
            ? this.filtered.length - 1
            : this.selectedIndex - 1;
      }
    } else if (matchesKey(data, Key.down) || matchesKey(data, "ctrl+n")) {
      if (this.filtered.length) {
        this.selectedIndex =
          this.selectedIndex === this.filtered.length - 1
            ? 0
            : this.selectedIndex + 1;
      }
    } else if (matchesKey(data, Key.enter)) {
      const plan = this.filtered[this.selectedIndex];
      if (plan) this.done(plan);
      return;
    } else {
      this.input.handleInput(data);
      this.applyFilter();
    }
    this.requestRender();
  }
}

async function choosePlan(ctx, plans, initialQuery) {
  return ctx.ui.custom((tui, theme, _keybindings, done) => {
    const container = new Container();
    container.addChild(new DynamicBorder((text) => theme.fg("accent", text)));
    const picker = new PlanPicker(
      plans,
      initialQuery,
      theme,
      done,
      () => tui.requestRender(),
    );
    container.addChild(picker);
    container.addChild(new DynamicBorder((text) => theme.fg("accent", text)));

    return {
      get focused() {
        return picker.focused;
      },
      set focused(value) {
        picker.focused = value;
      },
      render(width) {
        return container.render(width);
      },
      invalidate() {
        container.invalidate();
      },
      handleInput(data) {
        picker.handleInput(data);
      },
    };
  });
}

export default function implementPlanExtension(pi) {
  pi.registerCommand("implement-plan", {
    description: "Pick a plan, start a fresh session, and implement it",
    handler: async (args, ctx) => {
      if (ctx.mode !== "tui") {
        ctx.ui.notify("/implement-plan requires TUI mode", "error");
        return;
      }
      if (!ctx.isIdle()) {
        ctx.ui.notify("Wait for the current agent run to finish", "warning");
        return;
      }

      const plansRoot = expandHome(
        process.env.PI_PLANS_ROOT || DEFAULT_PLANS_ROOT,
      );
      let plans;
      try {
        plans = await discoverPlans(plansRoot);
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        ctx.ui.notify(`Could not read plans from ${plansRoot}: ${message}`, "error");
        return;
      }

      if (plans.length === 0) {
        ctx.ui.notify(`No plans with Status metadata found in ${plansRoot}`, "warning");
        return;
      }

      const plan = await choosePlan(ctx, plans, args.trim());
      if (!plan) return;
      if (plan.completed) {
        ctx.ui.notify(`Implemented: ${plan.title}`, "info");
        return;
      }

      const cwd = ctx.cwd;
      const prompt = buildImplementationPrompt(plan, cwd);
      const result = await ctx.newSession({
        withSession: async (replacementCtx) => {
          replacementCtx.ui.notify(`Implementing: ${plan.title}`, "info");
          await replacementCtx.sendUserMessage(prompt);
        },
      });

      if (result.cancelled) {
        ctx.ui.notify("New session cancelled", "info");
      }
    },
  });
}
