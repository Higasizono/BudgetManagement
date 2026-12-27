// 未設定なら、画面と同じオリジンの /api/ を呼ぶ（AWS では Nginx が /api/ を Rails に転送する）
const baseUrl = import.meta.env.VITE_API_BASE_URL ?? ''

/** API が 2xx 以外を返したときの例外 */
export class ApiError extends Error {
  constructor(
    readonly status: number,
    path: string,
  ) {
    super(`API エラー: ${status} ${path}`)
    this.name = 'ApiError'
  }
}

/** API が 422 を返したときの例外。フィールドごとのエラーメッセージを持つ */
export class ValidationError extends ApiError {
  constructor(
    path: string,
    readonly errors: Record<string, string[]>,
  ) {
    super(422, path)
    this.name = 'ValidationError'
  }
}

async function request<T>(path: string, init: RequestInit = {}): Promise<T> {
  const response = await fetch(`${baseUrl}${path}`, {
    ...init,
    headers: { Accept: 'application/json', ...init.headers },
  })
  if (response.status === 422) {
    const body = (await response.json()) as { errors?: Record<string, string[]> }
    throw new ValidationError(path, body.errors ?? {})
  }
  if (!response.ok) {
    throw new ApiError(response.status, path)
  }
  // 204 は本文が無いため、JSON として読むとエラーになる
  if (response.status === 204) return undefined as T
  return (await response.json()) as T
}

/** バックエンドに GET リクエストを送り、JSON を返す */
export function getJson<T>(path: string): Promise<T> {
  return request<T>(path)
}

function sendJson<T>(method: 'POST' | 'PATCH' | 'PUT', path: string, body: unknown): Promise<T> {
  return request<T>(path, {
    method,
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  })
}

/** バックエンドに JSON を POST し、レスポンスの JSON を返す */
export function postJson<T>(path: string, body: unknown): Promise<T> {
  return sendJson<T>('POST', path, body)
}

/** バックエンドに JSON を PATCH し、レスポンスの JSON を返す */
export function patchJson<T>(path: string, body: unknown): Promise<T> {
  return sendJson<T>('PATCH', path, body)
}

/** バックエンドに JSON を PUT し、レスポンスの JSON を返す */
export function putJson<T>(path: string, body: unknown): Promise<T> {
  return sendJson<T>('PUT', path, body)
}

/** バックエンドに DELETE リクエストを送る */
export function deleteResource(path: string): Promise<void> {
  return request<void>(path, { method: 'DELETE' })
}
