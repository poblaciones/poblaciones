import { describe, it, expect } from './_harness.mjs';
import { alternate, pathOfItem, videoItem, videographyItem } from '../classes/viewerQueue.js';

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
