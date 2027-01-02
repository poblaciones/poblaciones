// «Me gusta» sin cuenta: el navegador recuerda lo elegido y se identifica ante el servidor con un valor al azar.
const LIKED_KEY = 'contentLikes';
const VISITOR_KEY = 'contentVisitor';
const MAX_LIKED = 1000;
const VISITOR_BYTES = 16;

export function isLiked(storage, key) {
	return likedKeys(storage).includes(key);
}

export function rememberLike(storage, key, liked) {
	const keys = likedKeys(storage).filter((other) => other !== key);
	if (liked) {
		keys.unshift(key);
	}
	storage.setItem(LIKED_KEY, JSON.stringify(keys.slice(0, MAX_LIKED)));
}

export function visitorId(storage) {
	let id = storage.getItem(VISITOR_KEY);
	if (id === null) {
		const bytes = crypto.getRandomValues(new Uint8Array(VISITOR_BYTES));
		id = Array.from(bytes, (byte) => byte.toString(16).padStart(2, '0')).join('');
		storage.setItem(VISITOR_KEY, id);
	}
	return id;
}

function likedKeys(storage) {
	const text = storage.getItem(LIKED_KEY);
	if (text === null) {
		return [];
	}
	return JSON.parse(text);
}
