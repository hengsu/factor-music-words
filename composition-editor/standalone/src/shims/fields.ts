// Standalone shim for @hatch/space-sdk/fields (build-time macro in Space).
// In the Space runtime actionFields() expands to per-field input attributes
// (maxLength etc.) derived from the zod schemas. Standalone we return empty
// attribute objects; server-side validation in server.ts enforces the same
// limits, so this is a UI hint loss only.
export function actionFields<T>(): Record<string, Record<string, object>> {
  const field = new Proxy(
    {},
    { get: () => ({}) },
  ) as Record<string, object>;
  return new Proxy(
    {},
    { get: () => field },
  ) as Record<string, Record<string, object>>;
}
