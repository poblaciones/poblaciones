<template>
	<Modal :title="heading" ref="dialog" @hidden="onHidden" :showOk="false" :clickOutsideToClose="true" :maxWidth="440" :backgroundColor="backgroundColor">
		<div class="exIntro">Se descargan los elementos de la lista «{{ listName }}».</div>
		<div v-for="format in formats" :key="format.Key" class="exFormat">
			<button type="button" class="mp-btn" @click="choose(format.Key)">{{ format.Label }}</button>
			<span class="exNote">{{ format.Note }}</span>
		</div>
	</Modal>
</template>

<script>
	import Modal from '@/map/components/popups/modal';

	const FORMATS = [
		{ Key: 'csv', Label: 'CSV', Note: 'Solo marcadores y comentarios, con latitud y longitud.' },
		{ Key: 'geojson', Label: 'GeoJSON', Note: 'Marcadores, líneas y zonas.' },
		{ Key: 'kml', Label: 'KML', Note: 'Marcadores, líneas y zonas. Se abre en Google Earth y en QGIS.' }
	];

	// Elección del formato de descarga de una lista.
	export default {
		name: 'exportItems',
		props: [
			'backgroundColor'
		],
		components: {
			Modal
		},
		data() {
			return {
				list: { Name: '' },
				formats: FORMATS,
				chosen: null,
				closePromise: null
			};
		},
		computed: {
			heading() {
				return 'Descargar elementos';
			},
			listName() {
				return this.list.Name;
			}
		},
		methods: {
			// list: { Name }. Devuelve una promesa con la clave del formato elegido, o con null si se cerró sin elegir.
			show(list) {
				var loc = this;
				this.list = list;
				this.chosen = null;
				this.$refs.dialog.show();
				return new Promise(function (resolve) {
					loc.closePromise = resolve;
				});
			},
			choose(key) {
				this.chosen = key;
				this.close();
			},
			close() {
				this.$refs.dialog.close();
			},
			onHidden() {
				if (this.closePromise) {
					this.closePromise(this.chosen);
					this.closePromise = null;
				}
			}
		}
	};
</script>

<style scoped>
	.exIntro { margin-bottom: 12px; line-height: 1.4; }
	.exFormat { display: flex; align-items: center; gap: 12px; margin-bottom: 8px; }
	.exFormat .mp-btn { min-width: 90px; }
	.exNote { color: var(--mp-text-faint); font-size: 12px; line-height: 1.4; }
</style>
