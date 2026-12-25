/** API: всё, что приходит на /api/**, обслуживает Laravel (routes/api.php) */
export default defineEventHandler(proxyToLaravel);
