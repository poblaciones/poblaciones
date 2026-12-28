import { describe, it, expect } from './_harness.mjs';
import { formatTime, parseTime, youtubeChapterProblems, youtubeChapters } from '../classes/chapters.js';
import { youtubeDescription } from '../classes/youtube.js';

describe('Capítulos y YouTube');

it('formatea y lee tiempos', () => {
	expect(formatTime(0)).toBe('00:00');
	expect(formatTime(91)).toBe('01:31');
	expect(formatTime(3723)).toBe('1:02:03');
	expect(parseTime('1:31')).toBe(91);
	expect(parseTime('90')).toBe(90);
	expect(parseTime('1:02:03')).toBe(3723);
	expect(parseTime('1:75')).toBe(null);
	expect(parseTime('')).toBe(null);
});

it('agrega el capítulo inicial que exige YouTube', () => {
	const chapters = youtubeChapters([{ Second: 40, Caption: 'B' }, { Second: 20, Caption: 'A' }]);
	expect(chapters.map((chapter) => chapter.Second)).toEqual([0, 20, 40]);
});

it('adelanta a cero un primer capítulo cercano al inicio', () => {
	const chapters = youtubeChapters([{ Second: 3, Caption: 'A' }, { Second: 30, Caption: 'B' }]);
	expect(chapters.map((chapter) => chapter.Second)).toEqual([0, 30]);
});

it('informa por qué YouTube no mostraría los capítulos', () => {
	const problems = youtubeChapterProblems([{ Second: 0, Caption: 'A' }, { Second: 5, Caption: 'B' }], 60);
	expect(problems.length).toBe(2);
	expect(youtubeChapterProblems([], 60)).toEqual([]);
});

it('arma la descripción para YouTube con el bloque fijo de redes', () => {
	const video = {
		Slug: 'mapa', Description: 'Texto', Credits: 'Música: x',
		Chapters: [{ Second: 0, Caption: 'Uno' }]
	};
	const links = [{ Caption: 'Instagram', Url: 'https://instagram.com/poblacionesar' }];
	const description = youtubeDescription(video, links, undefined, 'https://poblaciones.org');
	expect(description).toBe('Poblaciones: https://poblaciones.org\nInstagram: https://instagram.com/poblacionesar\n\n'
		+ 'Texto\n\nVer en Poblaciones: https://poblaciones.org/content/video/mapa\n\nMúsica: x\n\n00:00 Uno');
});
