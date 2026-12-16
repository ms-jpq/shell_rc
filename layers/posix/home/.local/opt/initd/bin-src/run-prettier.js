#!/usr/bin/env -S -- node
"use strict"

import { ok } from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { existsSync } from "node:fs"
import { devNull } from "node:os"
import { dirname, extname, join, resolve } from "node:path"
import { exit, stdin, stdout } from "node:process"
import { pipeline } from "node:stream/promises"
import { parseArgs } from "node:util"

const {
  values: { filename, tabsize },
  positionals,
} = parseArgs({
  allowPositionals: true,
  options: {
    filename: { type: "string" },
    sort: { type: "boolean" },
    tabsize: { type: "string" },
  },
})
ok(filename)
ok(tabsize)

const root = dirname(resolve(filename))

const plugins = {
  [join("@prettier", "plugin-xml", "src", "plugin.js")]: [/^xml$/, true],
  [join("@typespec", "prettier-plugin-typespec", "dist", "index.js")]: [
    /^(tsp|typespec)$/,
    true,
  ],
  [join("prettier-plugin-awk", "out", "index.js")]: [/^awk$/, true],
  [join("prettier-plugin-nginx", "dist", "esm", "index.js")]: [/^nginx$/, true],
  [join("prettier-plugin-organize-imports", "index.js")]: [
    /^(js|ts)x?$/,
    false,
  ],
}

const more_args = new Map([
  [/^json$/, ["--parser=jsonc", "--trailing-comma=none"]],
])

/** @param {...string} parts */
const lookup = (...parts) => {
  for (let dir = root; ; dir = dirname(dir)) {
    const path = join(dir, "node_modules", ...parts)
    if (dir === dirname(dir)) {
      return undefined
    }
    if (existsSync(path)) {
      return path
    }
  }
}

const argv = (async function* () {
  const ext = extname(filename).substring(1)
  yield `--stdin-filepath=${filename}`
  yield `--tab-width=${tabsize}`
  yield `--log-level=warn`
  yield `--ignore-path=${devNull}`

  for (const [plugin, [re, required]] of Object.entries(plugins)) {
    if (!re.test(ext)) {
      continue
    }
    const path = lookup(plugin)
    if (path) {
      yield `--plugin=${path}`
    } else if (required) {
      await pipeline(stdin, stdout)
      exit(0)
    }
  }

  for (const [re, args] of more_args) {
    if (ext.match(re)) {
      yield* args
    }
  }
  yield* positionals
})()

const { error, status, signal } = spawnSync(
  lookup(".bin", "prettier") ?? "prettier",
  await Array.fromAsync(argv),
  {
    stdio: "inherit",
  },
)

if (error?.code === "ENOENT") {
  await pipeline(stdin, stdout)
} else if (error) {
  throw error
} else if (signal) {
  throw signal
} else {
  if ((process.exitCode = status ?? undefined) !== 0) {
    await pipeline(stdin, stdout)
  }
}
