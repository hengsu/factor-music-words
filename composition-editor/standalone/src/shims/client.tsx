// Standalone shims for @hatch/space-sdk/client.
// Only the surface the composition editor actually uses is implemented.
import { QueryClient } from "@tanstack/react-query";

export const spaceQueryClient = new QueryClient();

export function SafeAreaTopScrim(_props: { backgroundColor?: string }) {
  return null;
}

type ActionFn = (args: unknown) => Promise<unknown>;

// Same wire shape as the Space runtime: POST {action, args} to ./actions,
// response body is the action's return value as JSON.
export function createActionClient<T>(): {
  [K in keyof T]: ActionFn;
} {
  return new Proxy(
    {},
    {
      get(_target, prop) {
        if (typeof prop !== "string") return undefined;
        return async (args: unknown) => {
          const res = await fetch("./actions", {
            method: "POST",
            headers: { "content-type": "application/json" },
            body: JSON.stringify({ action: prop, args: args ?? {} }),
          });
          const data = await res.json().catch(() => null);
          if (!res.ok) {
            const message =
              data && typeof data === "object" && "error" in data
                ? String((data as { error: unknown }).error)
                : `action ${prop} failed: HTTP ${res.status}`;
            throw new Error(message);
          }
          return data;
        };
      },
    },
  ) as { [K in keyof T]: ActionFn };
}

export type ApiRequest<T, K extends keyof T> = Parameters<
  T[K] extends (...a: never[]) => unknown ? T[K] : never
>[0];
export type ApiResponse<T, K extends keyof T> = Awaited<
  ReturnType<T[K] extends (...a: never[]) => Promise<unknown> ? T[K] : never>
>;
