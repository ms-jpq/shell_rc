#!/usr/bin/env -S -- node
"use strict"

import { ok } from "node:assert/strict"
import { createRequire } from "node:module"
import { EOL, homedir } from "node:os"
import { join } from "node:path"
import { exit, stdin, stdout } from "node:process"
import { text } from "node:stream/consumers"
import { pipeline } from "node:stream/promises"
import { pathToFileURL } from "node:url"

/**
 * @import { Blockquote, Definition, Paragraph, Root, Nodes } from "mdast"
 * @import { Options } from "mdast-util-to-markdown"
 * @import { Plugin, Processor } from "unified"
 * @import { Construct, TokenizeContext } from "micromark-util-types"
 * @typedef {{
 *   "mdast-util-to-markdown": typeof import("mdast-util-to-markdown"),
 *   "remark-frontmatter": typeof import("remark-frontmatter"),
 *   "remark-gfm": typeof import("remark-gfm"),
 *   "remark-parse": typeof import("remark-parse"),
 *   "remark-stringify": typeof import("remark-stringify"),
 *   "unist-util-visit": typeof import("unist-util-visit"),
 *   unified: typeof import("unified"),
 * }} Modules
 */

const _import = (() => {
  const require = createRequire(
    join(homedir(), ".local", "nix", "share", "remark", "_.js"),
  )
  /**
   * @template {keyof Modules} Name
   * @param {Name} specifier
   * @returns {Promise<Modules[Name]>}
   */
  return (specifier) => import(pathToFileURL(require.resolve(specifier)).href)
})()

const [
  { defaultHandlers },
  { default: frontmatter },
  { default: gfm },
  { default: parse },
  { default: stringify },
  { visit },
  { unified },
] = await (async () => {
  try {
    return await Promise.all([
      _import("mdast-util-to-markdown"),
      _import("remark-frontmatter"),
      _import("remark-gfm"),
      _import("remark-parse"),
      _import("remark-stringify"),
      _import("unist-util-visit"),
      _import("unified"),
    ])
  } catch {
    await pipeline(stdin, stdout)
    exit(0)
  }
})()

const remark = unified().use(parse).use(stringify).freeze()

const SYN = {
  lineEnding: /\r\n|\n|\r/,
  trailingNewline: /\n$/,
  trailingNewlines: /\n+$/,
  space: /^[ \t]/,
  indent: /^ */,
  markdown: new Set(["markdown", "md"]),
  marker: ">>>",
  reply: "> |",
  quote: ">",
}

const PREFIXES = [
  {
    prefix: SYN.marker,
    spellings: [SYN.marker],
    parent: SYN.reply,
  },
  { prefix: SYN.reply, spellings: [SYN.reply, ">|", ">\t|"] },
  { prefix: SYN.quote, spellings: [SYN.quote] },
]
  .flatMap(({ spellings, ...rule }) =>
    spellings.map((spelling) => ({ ...rule, spelling })),
  )
  .sort((left, right) => right.spelling.length - left.spelling.length)

/** @type {Plugin<[{ length: number }], Root>} */
const xformContent =
  ({ length }) =>
  (tree) => {
    tree.children = tree.children.filter(
      (node) => (node.position?.start.offset ?? length) < length,
    )
    visit(tree, "code", (node) => {
      if (SYN.markdown.has(node.lang ?? "")) {
        node.value = format(node.value).replace(SYN.trailingNewline, "")
      }
    })
  }

/** @type {Plugin<[], Root>} */
const xformList = () => (tree) =>
  visit(tree, "list", (node) => {
    node.spread = true
    for (const item of node.children) {
      item.spread = true
    }
  })

/**
 * @param {Paragraph} para
 * @returns {Paragraph[]}
 */
const splitParagraph = (para) => {
  /** @type {Paragraph["children"]} */
  let current = []
  /** @type {Paragraph["children"][]} */
  const groups = [current]
  for (const child of para.children) {
    const prev = current.at(-1)
    if (
      child.type === "strong" &&
      prev?.type === "text" &&
      SYN.trailingNewline.test(prev.value)
    ) {
      prev.value = prev.value.replace(SYN.trailingNewlines, "")
      if (!prev.value) {
        current.pop()
      }
      current = []
      groups.push(current)
    }
    current.push(child)
  }
  return groups.length === 1
    ? [para]
    : groups.map((children) => ({ type: "paragraph", children }))
}

/** @type {Plugin<[], Root>} */
const xformParagraph = () => (tree) => {
  visit(tree, "paragraph", (node, index, parent) => {
    if (parent === undefined || index === undefined) {
      return
    }
    const split = splitParagraph(node)
    if (split.length === 1) {
      return
    }
    parent.children.splice(index, 1, ...split)
    return index + split.length
  })
}

/** @param {Blockquote} node @returns {Set<number>} */
const literalLines = (node) => {
  const literal = new Set()
  visit(node, (child) => {
    if (
      child !== node &&
      ["blockquote", "paragraph", "heading"].includes(child.type)
    ) {
      return "skip"
    }
    if (!["code", "html", "table"].includes(child.type)) {
      return
    }
    ok(child.position)
    for (
      let line = child.position.start.line;
      line <= child.position.end.line;
      line++
    ) {
      literal.add(line)
    }
  })
  return literal
}

/**
 * @typedef {{ prefix: string, lines: string[] }} PrefixBlock
 * @param {Blockquote} node
 * @param {{ source: string, prefix: string }} options
 * @returns {PrefixBlock[]}
 */
const quoteBlocks = (node, { source, prefix }) => {
  ok(node.position)
  const { start, end } = node.position
  const literal = literalLines(node)
  const rules = PREFIXES.filter(
    (rule) => !rule.parent || rule.parent === prefix,
  )
  /** @type {PrefixBlock[]} */
  const blocks = []
  /** @type {PrefixBlock | undefined} */
  let current
  for (const [index, raw] of source
    .slice(start.offset, end.offset)
    .split(SYN.lineEnding)
    .entries()) {
    const line = index
      ? raw.replace(SYN.indent, (indent) => indent.slice(start.column - 1))
      : raw
    const rule = rules.find(
      (rule) =>
        (!literal.has(start.line + index) || rule.prefix === SYN.quote) &&
        line.startsWith(rule.spelling),
    )
    const content = rule
      ? line.slice(rule.spelling.length).replace(SYN.space, "")
      : line
    const endsMarker = current?.prefix === SYN.marker && !rule
    if (
      !current ||
      endsMarker ||
      (content.trim() && rule && rule.prefix !== current.prefix)
    ) {
      current = {
        prefix: rule?.prefix ?? (endsMarker ? "" : SYN.quote),
        lines: [],
      }
      blocks.push(current)
    }
    current.lines.push(content)
  }
  return blocks
}

/** @param {string} text @param {string} prefix @returns {string} */
const quote = (text, prefix) =>
  text
    .replace(SYN.trailingNewline, "")
    .split(SYN.lineEnding)
    .map((line) => (line && prefix ? prefix + " " + line : prefix || line))
    .join(EOL)

/** @param {Nodes} node @returns {boolean} */
const needsPlainQuote = (node) =>
  node.type === "table" ||
  node.type === "code" ||
  ("children" in node && node.children.some(needsPlainQuote))

/**
 * @typedef {Omit<Options, "handlers"> & { handlers: Partial<typeof defaultHandlers> }} MarkdownExtension
 * @param {Processor<Root, Root, Root, Root, string>} processor
 * @param {MarkdownExtension} extension
 * @returns {void}
 */
const addMarkdownExtension = (processor, extension) => {
  processor.data("toMarkdownExtensions", [
    ...(processor.data("toMarkdownExtensions") ?? []),
    extension,
  ])
}

/**
 * @param {{ processor: Processor<Root, Root, Root, Root, string>, prefix: string }} options
 * @returns {void}
 */
const xformReply = ({ processor, prefix }) =>
  addMarkdownExtension(processor, {
    handlers: {
      root: (root, parent, state, info) => {
        if (prefix !== SYN.reply) {
          const rendered = defaultHandlers.root(root, parent, state, info)
          return prefix ? quote(rendered, prefix) + EOL : rendered
        }
        return (
          root.children
            .map((child) =>
              defaultHandlers.root(
                { type: "root", children: [child] },
                parent,
                state,
                info,
              ),
            )
            .map((rendered) => ({
              rendered,
              prefix: needsPlainQuote(processor.parse(rendered))
                ? SYN.quote
                : SYN.reply,
            }))
            .map(({ rendered, prefix }, index, blocks) => {
              const body = quote(rendered, prefix)
              const separator =
                prefix === SYN.quote || blocks[index - 1]?.prefix === SYN.quote
                  ? SYN.quote
                  : SYN.reply
              return (index ? EOL + separator + EOL : "") + body
            })
            .join("") + EOL
        )
      },
    },
  })

/**
 * @param {Root} tree
 * @returns {string}
 */
const declarations = (tree) => {
  /** @type {Definition[]} */
  const children = []
  visit(tree, "definition", (node) => {
    children.push(node)
  })
  return remark.stringify({ type: "root", children })
}

/**
 * @param {{ processor: Processor<Root, Root, Root, Root, string>, source: string, prefix: string, definitions: string }} options
 * @returns {void}
 */
const xformBlockquote = ({ processor, source, prefix, definitions }) =>
  addMarkdownExtension(processor, {
    handlers: {
      blockquote: (node) => {
        const blocks = quoteBlocks(node, { source, prefix })
        const local = declarations(
          processor.parse(
            blocks.map(({ lines }) => lines.join(EOL)).join(EOL + EOL),
          ),
        )
        return blocks
          .map(({ prefix, lines }) =>
            format(lines.join(EOL), {
              definitions: [local, definitions].filter(Boolean).join(EOL),
              prefix,
            }).replace(SYN.trailingNewline, ""),
          )
          .join(
            node.children.some(needsPlainQuote)
              ? EOL + SYN.quote + EOL
              : EOL + EOL,
          )
      },
    },
  })

const dotList = (() => {
  const dot = "•".charCodeAt(0)
  const dash = "-".charCodeAt(0)

  /** @param {TokenizeContext} context @returns {Construct} */
  const markdownList = ({ parser }) => {
    const rules = parser.constructs.document[dash]
    const list = [rules].flat().find((rule) => rule?.name === "list")
    ok(list)
    return list
  }

  /** @type {Construct} */
  const listRule = {
    tokenize(effects, yes, no) {
      const start = markdownList(this).tokenize.call(this, effects, yes, no)
      return (code) => {
        if (code === dot && !this.containerState.type) {
          this.containerState.type = "listUnordered"
          effects.enter("listUnordered", { _container: true })
        }
        if (this.containerState.type && (code === dot || code === dash)) {
          this.containerState.marker = code
        }
        return start(code)
      }
    },
    continuation: {
      tokenize(effects, yes, no) {
        const list = markdownList(this)
        ok(list.continuation)
        return list.continuation.tokenize.call(
          this,
          {
            ...effects,
            attempt: (construct, ...states) =>
              effects.attempt(
                construct === list ? listRule : construct,
                ...states,
              ),
          },
          yes,
          no,
        )
      },
    },
    exit(effects) {
      effects.exit("listUnordered")
    },
  }
  return { document: { [dot]: listRule, [dash]: listRule } }
})()

/**
 * @param {string} input
 * @param {{ definitions?: string, prefix?: string }} options
 * @returns {string}
 */
const format = (input, { definitions = "", prefix = "" } = {}) => {
  const parser = remark()
    .data("settings", {
      bullet: "-",
      bulletOrdered: ")",
      resourceLink: true,
      rule: "-",
      ruleSpaces: true,
    })
    .use(frontmatter, ["yaml", "toml"])
    .use(gfm)
    .data("micromarkExtensions", [dotList])
    .use(xformContent, { length: input.length })
    .use(xformList)
    .use(xformParagraph)

  const source = definitions ? input + EOL + EOL + definitions : input
  const tree = parser.runSync(parser.parse(source))

  const combinedDefinitions = [declarations(tree), definitions]
    .filter(Boolean)
    .join(EOL)

  const processor = parser()
  return processor
    .use(xformReply, { processor, prefix })
    .use(xformBlockquote, {
      processor,
      source,
      prefix,
      definitions: combinedDefinitions,
    })
    .stringify(tree)
}

stdout.write(
  format(await text(stdin))
    .split(SYN.lineEnding)
    .join(EOL),
)
