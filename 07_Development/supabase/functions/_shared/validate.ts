// Tiny dependency-free validator. Every limit comes from _shared/limits.ts,
// which cites the PRD line it enforces.

export type Rule = (value: unknown, key: string) => string | null;
export type Schema = Record<string, Rule>;
export type Result<T> = { ok: true; value: T } | { ok: false; errors: string[] };

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export const v = {
  optional(rule: Rule): Rule {
    return (x, k) => (x === undefined || x === null || x === "" ? null : rule(x, k));
  },
  string(min: number, max: number): Rule {
    return (x, k) =>
      typeof x !== "string" ? `${k}: must be text`
      : x.trim().length < min ? `${k}: at least ${min} characters`
      : [...x].length > max ? `${k}: at most ${max} characters`
      : null;
  },
  uuid(): Rule {
    return (x, k) => (typeof x === "string" && UUID.test(x) ? null : `${k}: must be a UUID`);
  },
  oneOf<T extends string>(values: readonly T[]): Rule {
    return (x, k) => (typeof x === "string" && (values as readonly string[]).includes(x) ? null : `${k}: must be one of ${values.join(", ")}`);
  },
  int(min: number, max: number): Rule {
    return (x, k) => (Number.isInteger(x) && (x as number) >= min && (x as number) <= max ? null : `${k}: whole number ${min}–${max}`);
  },
  bool(): Rule {
    return (x, k) => (typeof x === "boolean" ? null : `${k}: must be true or false`);
  },
  isTrue(): Rule {
    return (x, k) => (x === true ? null : `${k}: must be ticked`);
  },
  literal(expected: string): Rule {
    return (x, k) => (x === expected ? null : `${k}: must be "${expected}"`);
  },
  httpsUrl(): Rule {
    return (x, k) => {
      if (typeof x !== "string" || x.length > 500) return `${k}: must be a link`;
      try {
        return ["http:", "https:"].includes(new URL(x).protocol) ? null : `${k}: must be a web link`;
      } catch {
        return `${k}: must be a link`;
      }
    };
  },
  email(): Rule {
    return (x, k) => (typeof x === "string" && x.length <= 254 && /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(x) ? null : `${k}: must be an email`);
  },
  array(rule: Rule, min: number, max: number): Rule {
    return (x, k) => {
      if (!Array.isArray(x)) return `${k}: must be a list`;
      if (x.length < min || x.length > max) return `${k}: ${min}–${max} items`;
      for (let i = 0; i < x.length; i++) {
        const e = rule(x[i], `${k}[${i}]`);
        if (e) return e;
      }
      return null;
    };
  },
  /** A storage path inside the caller's own folder: "<uid>/<file>". */
  ownPath(uid: string, ext: string[]): Rule {
    return (x, k) =>
      typeof x === "string" && x.startsWith(`${uid}/`) && !x.includes("..") && ext.some((e) => x.endsWith(e))
        ? null
        : `${k}: must be a file you uploaded (${ext.join(", ")})`;
  },
};

/** Checks every key in `schema`. Unknown keys are dropped. */
export function validate<T>(body: Record<string, unknown>, schema: Schema): Result<T> {
  const errors: string[] = [];
  const value: Record<string, unknown> = {};
  for (const [key, rule] of Object.entries(schema)) {
    const e = rule(body[key], key);
    if (e) errors.push(e);
    else if (body[key] !== undefined) value[key] = typeof body[key] === "string" ? (body[key] as string).trim() : body[key];
  }
  return errors.length ? { ok: false, errors } : { ok: true, value: value as T };
}
