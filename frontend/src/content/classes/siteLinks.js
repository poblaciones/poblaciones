// En un teléfono, el menú y el pie se limitan a lo que se usa desde allí.
const DESKTOP_ONLY_URL = /CHANGELOG\.md$/i;

export function isForPhones(link) {
	return !DESKTOP_ONLY_URL.test(link.Url || '');
}
