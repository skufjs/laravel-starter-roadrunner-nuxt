import type { H3Event } from 'h3';

/**
 * Передать запрос в Laravel по тому же адресу: /api/users -> http://laravel-...:80/api/users
 * Для браузера это один сайт, поэтому CORS не нужен и работают cookie.
 */
export function proxyToLaravel(event: H3Event) {
  const { apiUrl } = useRuntimeConfig(event);
  const site = getRequestURL(event);

  // По этим заголовкам Laravel узнаёт домен, https и адрес посетителя
  const headers: Record<string, string> = {
    'x-forwarded-host': site.host,
    'x-forwarded-proto': site.protocol.replace(':', ''),
    'x-forwarded-port': site.port || (site.protocol === 'https:' ? '443' : '80'),
  };
  const ip = getRequestIP(event, { xForwardedFor: true });
  if (ip && !getRequestHeader(event, 'x-forwarded-for')) headers['x-forwarded-for'] = ip;

  // Sanctum узнаёт свой сайт по Referer. Когда страницу создаёт сервер, там адрес,
  // откуда пришёл посетитель (например, поисковик), и вошедший выглядел бы гостем
  if (event.method === 'GET' && getRequestHeader(event, 'cookie')) {
    headers.referer = `${site.origin}/`;
  }

  return proxyRequest(event, apiUrl.replace(/\/+$/, '') + event.path, {
    headers,
    // Перенаправления отдаём браузеру, а не выполняем на сервере
    fetchOptions: { redirect: 'manual' },
  });
}
