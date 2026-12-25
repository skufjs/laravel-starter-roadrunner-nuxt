/** Сайт запущен. API здесь не проверяем: для этого есть /api/health */
export default defineEventHandler(() => ({ status: 'ok' }));
