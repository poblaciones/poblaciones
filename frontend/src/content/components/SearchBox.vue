<template>
	<form class="ct-search" :class="{ 'ct-search-open': isOpen }" role="search" @submit.prevent="submit">
		<!-- En pantallas angostas el campo está plegado en este botón y, desplegado, ocupa el ancho del encabezado. -->
		<button type="button" class="ct-search-toggle" :aria-label="toggleCaption" :aria-expanded="String(isOpen)" @mousedown.prevent @click="toggle">
			<svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round">
				<path v-if="isOpen" d="M6 6l12 12M18 6L6 18" />
				<path v-else d="M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14zM16.2 16.2L21 21" />
			</svg>
		</button>
		<input ref="input" v-model="text" type="search" placeholder="Buscar un lugar, un tema o una persona" aria-label="Buscar" role="combobox"
			:aria-expanded="String(options.length > 0)" autocomplete="off" @input="schedule" @keydown.down.prevent="move(1)"
			@keydown.up.prevent="move(-1)" @keydown.esc="fold" @blur="closeLater">
		<ul v-if="options.length > 0" class="ct-suggestions" role="listbox">
			<li v-for="(option, index) in options" :key="option.key" role="option" :aria-selected="String(index === current)"
				:class="{ 'ct-current': index === current }">
				<button type="button" @mousedown.prevent="open(option)"><b>{{ option.caption }}</b> <span class="ct-soft">{{ option.detail }}</span></button>
			</li>
		</ul>
	</form>
</template>

<script>
import Api from '../classes/Api';
import { personPath, writeFigure } from '../classes/searchLinks';

const WAIT_MS = 200;
const MIN_LENGTH = 2;

export default {
	name: 'SearchBox',
	data() {
		return { text: '', options: [], current: -1, timer: null, isOpen: false };
	},
	computed: {
		toggleCaption() {
			if (this.isOpen) {
				return 'Cerrar el buscador';
			}
			return 'Buscar';
		}
	},
	watch: {
		$route(route, previous) {
			if (route.path !== previous.path) {
				this.fold();
			}
		}
	},
	methods: {
		schedule() {
			clearTimeout(this.timer);
			this.timer = setTimeout(this.suggest, WAIT_MS);
		},
		suggest() {
			const text = this.text.trim();
			if (text.length < MIN_LENGTH) {
				this.close();
			} else {
				Api.search(text, true).then((result) => {
					// Se descarta una respuesta atrasada.
					if (text === this.text.trim()) {
						this.options = optionsOf(result);
						this.current = -1;
					}
				});
			}
		},
		move(direction) {
			const count = this.options.length;
			if (count > 0) {
				this.current = (this.current + direction + count + 1) % (count + 1);
				if (this.current === count) {
					this.current = -1;
				}
			}
		},
		submit() {
			if (this.current >= 0) {
				this.open(this.options[this.current]);
			} else if (this.text.trim() !== '') {
				clearTimeout(this.timer);
				this.fold();
				this.navigate({ path: '/buscar', query: { q: this.text.trim() } });
			}
		},
		open(option) {
			this.fold();
			if (option.address) {
				window.location.href = option.address;
			} else {
				this.navigate(option.path);
			}
		},
		navigate(location) {
			if (this.$router.resolve(location).route.fullPath !== this.$route.fullPath) {
				this.$router.push(location);
			}
		},
		toggle() {
			if (this.isOpen) {
				this.fold();
			} else {
				this.isOpen = true;
				this.$nextTick(() => this.$refs.input.focus());
			}
		},
		/** Sin el foco, el teléfono retira el teclado. */
		fold() {
			this.close();
			this.isOpen = false;
			this.$refs.input.blur();
		},
		close() {
			this.options = [];
			this.current = -1;
		},
		closeLater() {
			setTimeout(this.close, 100);
		}
	}
};

function optionsOf(result) {
	const options = [];
	result.Places.forEach(function (place) {
		options.push({ key: 'place' + place.Id, caption: place.Caption, detail: place.Description, path: '/lugar/' + place.Id });
	});
	result.People.forEach(function (person) {
		options.push({ key: person.Type + person.Slug, caption: person.Caption, detail: '', path: personPath(person) });
	});
	result.Figures.slice(0, 3).forEach(function (figure, index) {
		options.push({ key: 'figure' + index, caption: figure.Label + ' en ' + figure.PlaceCaption, detail: writeFigure(figure), path: '/lugar/' + figure.PlaceId });
	});
	result.Indicators.slice(0, 3).forEach(function (indicator) {
		options.push({ key: 'indicator' + indicator.Id, caption: indicator.Caption, detail: 'Indicador', address: window.host + indicator.Url });
	});
	result.Works.slice(0, 3).forEach(function (work) {
		options.push({ key: 'work' + work.Id, caption: work.Caption, detail: 'Cartografía', path: '/cartografia/' + work.Id });
	});
	result.Videos.slice(0, 3).forEach(function (video) {
		options.push({ key: 'video' + video.Id, caption: video.Caption, detail: 'Video', path: '/video/' + video.Slug });
	});
	return options;
}
</script>
