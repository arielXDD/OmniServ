import { getContext, setContext } from 'svelte';

// En el sitio publicado, los formularios mandan sus solicitudes al negocio de este slug.
// En el editor y en la galería no hay slug: los formularios solo muestran la confirmación de ejemplo.
const KEY = Symbol('omniserv-site');
export const setSiteSlug = (slug: string) => setContext(KEY, slug);
export const getSiteSlug = () => getContext<string | undefined>(KEY);
