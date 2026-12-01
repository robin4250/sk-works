import { preparationHandler131 } from './handler.mjs';
Deno.serve(preparationHandler131({ env: (name: string) => Deno.env.get(name) }));
