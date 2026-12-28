// Lo visto queda en el navegador y, con sesión iniciada, también en la cuenta.
import Vue from 'vue';
import Api from './Api';
import site from './site';

const STORAGE_KEY = 'contentSeen';
const RECENT_DAYS = 7;
const MAX_ENTRIES = 500;
const SOUND_MUTED = 'sound/muted';
const SOUND_ON = 'sound/on';

// Se lee al primer uso: el módulo también se carga donde no hay navegador.
const state = Vue.observable({ dates: null });

export function markSeen(key) {
	const date = new Date().toISOString();
	store(Object.assign({}, dates(), { [key]: date }));
	sendToAccount({ [key]: date });
}

export function isSeen(key) {
	return key in dates();
}

export function recentlySeenKeys() {
	const limit = new Date(Date.now() - RECENT_DAYS * 24 * 60 * 60 * 1000).toISOString();
	const seen = dates();
	return Object.keys(seen).filter((key) => seen[key] > limit);
}

/** Al conocerse la sesión, lo del navegador se suma a la cuenta, con la fecha más reciente. */
export function syncWithAccount() {
	sendToAccount(dates());
}

export function saveSoundPreference(isMuted) {
	if (isMuted) {
		markSeen(SOUND_MUTED);
	} else {
		markSeen(SOUND_ON);
	}
}

export function isSoundMuted() {
	return (dates()[SOUND_MUTED] || '') > (dates()[SOUND_ON] || '');
}

function sendToAccount(entries) {
	const account = site.account;
	if (!account || !account.User || !account.User.Logged) {
		return;
	}
	Api.syncSeen(entries).then((result) => {
		store(Object.assign({}, dates(), result.Items));
	});
}

function dates() {
	if (state.dates === null) {
		state.dates = readStored();
	}
	return state.dates;
}

function readStored() {
	const text = window.localStorage.getItem(STORAGE_KEY);
	if (text === null) {
		return {};
	}
	return JSON.parse(text);
}

function store(entries) {
	const newest = Object.keys(entries).sort((one, other) => entries[other].localeCompare(entries[one])).slice(0, MAX_ENTRIES);
	const kept = {};
	for (const key of newest) {
		kept[key] = entries[key];
	}
	state.dates = kept;
	window.localStorage.setItem(STORAGE_KEY, JSON.stringify(kept));
}
