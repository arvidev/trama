// The source maps of the exported screens (`<name>.<hash12>.map.json`,
// written by `trama export`, format 1) and the breakpoint verification on
// the lines of the screens DSL. No VS Code API here: it runs in tests.

import { createHash } from 'node:crypto';
import * as path from 'node:path';

/** A place in a screens package: a file relative to it, a line and a column (from 1). */
export interface SourcePlace {
  readonly file: string;
  readonly line: number;
  readonly column: number;
}

/** One `.map.json` file, as `TramaSourceMap` of trama_core writes it. */
export interface SourceMap {
  readonly screen: string;
  readonly hash: string;
  readonly package: string;
  readonly sourceHash: Readonly<Record<string, string>>;
  /** By step `location` (`root.on.tap[1]`) or `@node:<id>`; innermost place first. */
  readonly locations: Readonly<Record<string, readonly SourcePlace[]>>;
}

/** The source map format this extension reads. */
export const sourceMapFormat = 1;

/** Reads the text of a `.map.json` file; throws on another format. */
export function parseSourceMap(text: string): SourceMap {
  const json: unknown = JSON.parse(text);
  if (!isObject(json) || json.map !== sourceMapFormat) {
    throw new Error(`not a trama source map of format ${sourceMapFormat}`);
  }
  const text_ = (key: string): string => {
    const value = json[key];
    if (typeof value !== 'string') throw new Error(`"${key}" must be a text`);
    return value;
  };
  const locations: Record<string, SourcePlace[]> = {};
  if (isObject(json.locations)) {
    for (const [key, value] of Object.entries(json.locations)) {
      if (!Array.isArray(value)) throw new Error(`locations.${key} must be a list`);
      locations[key] = value.map((place, i) => {
        if (
          !Array.isArray(place) ||
          typeof place[0] !== 'string' ||
          typeof place[1] !== 'number' ||
          typeof place[2] !== 'number'
        ) {
          throw new Error(`locations.${key}[${i}] must be [file, line, column]`);
        }
        return { file: place[0], line: place[1], column: place[2] };
      });
    }
  }
  const sourceHash: Record<string, string> = {};
  if (isObject(json.sourceHash)) {
    for (const [file, hash] of Object.entries(json.sourceHash)) {
      if (typeof hash === 'string') sourceHash[file] = hash;
    }
  }
  return {
    screen: text_('screen'),
    hash: text_('hash'),
    package: text_('package'),
    sourceHash,
    locations,
  };
}

/** The SHA-256 of [bytes] in hex, as the map writes `sourceHash`. */
export function sha256(bytes: Uint8Array | string): string {
  return createHash('sha256').update(bytes).digest('hex');
}

/** The answer to one requested breakpoint line. */
export interface VerifiedLine {
  readonly verified: boolean;
  /** The line the breakpoint moves to (the requested one when unverified). */
  readonly line: number;
  /** The step locations the line stands for. */
  readonly locations: readonly string[];
  /** The screens the locations belong to. */
  readonly screens: readonly string[];
  readonly message?: string;
}

interface Indexed {
  readonly map: SourceMap;
  /** The folder of the screens package on disk. */
  readonly root: string;
}

/**
 * The maps of the workspace, by screen, with the verification of
 * breakpoints set on absolute paths of the screens files.
 */
export class SourceMapIndex {
  private readonly maps = new Map<string, Indexed>();

  /**
   * Adds [map], whose package lives in the folder [root]; it replaces an
   * earlier map of the same screen (add the newest last).
   */
  add(map: SourceMap, root: string): void {
    this.maps.set(map.screen, { map, root });
  }

  /** Forgets every map. */
  clear(): void {
    this.maps.clear();
  }

  /** How many screens have a map. */
  get size(): number {
    return this.maps.size;
  }

  /** The map of [screen], if any. */
  mapOf(screen: string): SourceMap | undefined {
    return this.maps.get(screen)?.map;
  }

  /** The absolute path of [place] of the map of [screen], or undefined when it is not on disk. */
  absolutePath(screen: string, place: SourcePlace): string | undefined {
    const indexed = this.maps.get(screen);
    return indexed && path.join(indexed.root, ...place.file.split('/'));
  }

  /** Whether some map points into the file at the absolute [file]. */
  covers(file: string): boolean {
    return this.entries(file).length > 0;
  }

  /**
   * Verifies the breakpoints on [lines] of the absolute [file]. A line
   * with steps is verified; an empty line moves to the next line below
   * that has steps; a line after the last step stays unverified.
   * [currentHash] is the SHA-256 of the file as it is now: when a map was
   * written from another version, the answer says the map is out of date.
   */
  verify(file: string, lines: readonly number[], currentHash?: string): VerifiedLine[] {
    const entries = this.entries(file);
    const stale = currentHash !== undefined && entries.some(({ map, relative }) => {
      const known = map.sourceHash[relative];
      return known !== undefined && known !== currentHash;
    });
    const staleNote = stale ? ' (source map out of date; run the export)' : '';
    return lines.map((requested) => {
      if (entries.length === 0) {
        return unverified(requested, 'no trama source map points to this file');
      }
      const mapped = this.linesWithSteps(entries);
      const line = mapped.find((candidate) => candidate >= requested);
      if (line === undefined) {
        return unverified(requested, `no trama step at or after this line${staleNote}`);
      }
      const locations: string[] = [];
      const screens = new Set<string>();
      for (const { map, relative } of entries) {
        for (const [location, places] of Object.entries(map.locations)) {
          if (location.startsWith('@node:')) continue;
          if (places.some((place) => place.file === relative && place.line === line)) {
            locations.push(location);
            screens.add(map.screen);
          }
        }
      }
      return {
        verified: true,
        line,
        locations,
        screens: [...screens],
        ...(stale ? { message: 'source map out of date; run the export' } : {}),
      };
    });
  }

  private linesWithSteps(entries: readonly { map: SourceMap; relative: string }[]): number[] {
    const lines = new Set<number>();
    for (const { map, relative } of entries) {
      for (const [location, places] of Object.entries(map.locations)) {
        if (location.startsWith('@node:')) continue;
        for (const place of places) if (place.file === relative) lines.add(place.line);
      }
    }
    return [...lines].sort((a, b) => a - b);
  }

  /** The maps that point into the absolute [file], with its path relative to their package. */
  private entries(file: string): { map: SourceMap; relative: string }[] {
    const out: { map: SourceMap; relative: string }[] = [];
    for (const { map, root } of this.maps.values()) {
      // A base_sdui maps the files of its micro_sdui as `../wallet/lib/...`.
      const relative = path.relative(root, file).split(path.sep).join('/');
      if (path.isAbsolute(relative)) continue;
      const points = Object.values(map.locations).some((places) =>
        places.some((place) => place.file === relative),
      );
      if (points) out.push({ map, relative });
    }
    return out;
  }
}

function unverified(line: number, message: string): VerifiedLine {
  return { verified: false, line, locations: [], screens: [], message };
}

function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}
