// The original MIME stays in object storage. Large mailing-list and tracking
// headers must not push the queue's JSON payload past its 128 KiB ceiling.
export function queueHeaders(headers: Headers | Record<string, string>): Record<string, string> {
	const entries = headers instanceof Headers ? Array.from(headers.entries()) : Object.entries(headers);
	const encoder = new TextEncoder();
	const budget = 96 * 1024;
	const all = Object.fromEntries(entries);
	if (encoder.encode(JSON.stringify(all)).length <= budget) return all;
	const important = /^(authentication-results|received-spf|arc-authentication-results|auto-submitted|precedence|x-auto-response-suppress|list-.*|from|reply-to|message-id|subject|return-path)$/i;
	entries.sort(([a], [b]) => Number(important.test(b)) - Number(important.test(a)));
	const result: Record<string, string> = Object.create(null);
	let remaining = budget - 2;
	for (const [key, value] of entries) {
		const bytes = encoder.encode(JSON.stringify({ [key]: value })).length;
		if (bytes > remaining || bytes > 32768) continue;
		result[key] = value;
		remaining -= bytes;
	}
	return result;
}
