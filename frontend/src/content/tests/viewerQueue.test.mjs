import { describe, it, expect } from './_harness.mjs';
import { alternate, mountedSlides, pathOfAuthor, pathOfItem, sharePathOfItem, videoItem, videographyItem } from '../classes/viewerQueue.js';

const videography = videographyItem({ PlaceId: 7, Topic: 'salud' });
const otherVideography = videographyItem({ PlaceId: 8, Topic: 'salud' });
const video = videoItem({ Id: 3, Slug: 'un-video' });

describe('Recorrido vertical');

it('cada elemento lleva a su página', () => {
	expect(pathOfItem(videography)).toBe('/lugar/7/salud');
	expect(pathOfItem(video)).toBe('/video/un-video');
});

it('alterna videografías y videos, y agrega al final las que sobran', () => {
	const keys = alternate([videography, otherVideography], [video], []).map((item) => item.Key);
	expect(keys).toEqual(['videography/7/salud', 'video/3', 'videography/8/salud']);
});

it('omite lo ya recorrido y lo repetido', () => {
	const keys = alternate([videography, videography], [video], ['video/3']).map((item) => item.Key);
	expect(keys).toEqual(['videography/7/salud']);
});

it('un reel con video largo deja detrás la página del largo y comparte la propia', () => {
	const reel = videoItem({ Id: 5, Slug: 'un-reel', LongSlug: 'el-largo' });
	expect(pathOfItem(reel)).toBe('/video/el-largo');
	expect(sharePathOfItem(reel)).toBe('/video/un-reel');
	expect(sharePathOfItem(videography)).toBe('/lugar/7/salud');
});

it('quien firma la pieza lleva a su página', () => {
	expect(pathOfAuthor({ Type: 'author', Slug: 'ana' })).toBe('/autor/ana');
	expect(pathOfAuthor({ Type: 'institution', Slug: 'uno' })).toBe('/institucion/uno');
});

it('se mantienen montadas la pieza actual y sus vecinas', () => {
	const items = ['a', 'b', 'c', 'd'];
	expect(mountedSlides(items, 1).map((slide) => slide.item + slide.offset)).toEqual(['a-1', 'b0', 'c1']);
	expect(mountedSlides(items, 0).map((slide) => slide.item)).toEqual(['a', 'b']);
});
