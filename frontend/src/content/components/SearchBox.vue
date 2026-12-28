<template>
	<form class="ct-search" role="search" @submit.prevent="submit">
		<input v-model="text" type="search" placeholder="Buscar un lugar, un tema o una persona" aria-label="Buscar" role="combobox"
			:aria-expanded="String(options.length > 0)" autocomplete="off" @input="schedule" @keydown.down.prevent="move(1)"
			@keydown.up.prevent="move(-1)" @keydown.esc="close" @blur="closeLater">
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
		return { text: '', options: [], current: -1, timer: null };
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
				this.close();
				this.navigate({ path: '/buscar', query: { q: this.text.trim() } });
			}
		},
		open(option) {
			this.close();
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
