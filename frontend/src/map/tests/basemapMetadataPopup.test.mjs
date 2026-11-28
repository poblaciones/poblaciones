import { describe, it, expect } from './_harness.mjs';
import { setupWindow, mountLite } from './fixtures.mjs';
import BasemapMetadata from '@/map/components/popups/basemapMetadata.vue';
import BasemapLayerSet from '@/map/classes/BasemapLayerSet';
import err from '@/common/framework/err';

function boundaryActive(withMetadata) {
	const version = {};
	if (withMetadata) {
		version.Metadata = { Name: 'Departamentos' };
	}
	return { properties: { Id: 12 }, SelectedVersion() { return version; } };
}

function open(activeLayersPromise) {
	const segMap = setupWindow();
	segMap.Clipping.FrameHasClippingCircle = function () { return false; };
	segMap.Clipping.FrameHasClippingRegionId = function () { return false; };
	segMap.EnsureBasemapLayerLoaded = function () { return activeLayersPromise; };
	const popup = mountLite(BasemapMetadata, {});
	popup.$refs = { dialog: { show() {} } };
	err.calls.length = 0;
	const layer = { Type: BasemapLayerSet.TYPE_BOUNDARY, Caption: 'Límites', Metadata: { Name: 'Límites' } };
	popup.show(layer);
	return popup;
}

describe('basemapMetadata: preparación de la descarga');

it('con capas activas arma un descargador por cada una', async () => {
	const popup = open(Promise.resolve([boundaryActive(true)]));
	expect(popup.loadingDownload).toBe(true);
	await Promise.resolve();
	await Promise.resolve();
	expect(popup.loadingDownload).toBe(false);
	expect(popup.downloaders).toHaveLength(1);
	expect(popup.downloaders[0].caption).toBe('Departamentos');
	expect(popup.downloadUnavailable).toBe(false);
});

it('sin capas activas avisa que la descarga no está disponible en lugar de dejar el campo vacío', async () => {
	const popup = open(Promise.resolve([]));
	await Promise.resolve();
	await Promise.resolve();
	expect(popup.downloaders).toHaveLength(0);
	expect(popup.downloadUnavailable).toBe(true);
});

it('un error al armar el descargador se informa y no queda oculto', async () => {
	const popup = open(Promise.resolve([boundaryActive(false)]));
	await Promise.resolve();
	await Promise.resolve();
	expect(popup.loadingDownload).toBe(false);
	expect(popup.downloadUnavailable).toBe(true);
	expect(err.calls).toHaveLength(1);
	expect(err.calls[0].code).toBe('prepareDownload');
});

it('un pedido rechazado se informa', async () => {
	const popup = open(Promise.reject(new Error('sin red')));
	await Promise.resolve();
	await Promise.resolve();
	expect(popup.downloadUnavailable).toBe(true);
	expect(err.calls).toHaveLength(1);
});
