// «Por tipo» o «Todo»: se conserva entre páginas y visitas.
const KEY = 'content.view';

export function readViewPreference() {
	if (window.localStorage.getItem(KEY) === 'all') {
		return 'all';
	}
	return 'types';
}

export function saveViewPreference(view) {
	window.localStorage.setItem(KEY, view);
}
