const baseUrl = import.meta.env.VITE_API_BASE_URL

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

/** バックエンドに GET リクエストを送り、JSON を返す */
export async function getJson<T>(path: string): Promise<T> {
  const response = await fetch(`${baseUrl}${path}`, {
    headers: { Accept: 'application/json' },
  })
  if (!response.ok) {
    throw new ApiError(response.status, path)
  }
  return (await response.json()) as T
}
