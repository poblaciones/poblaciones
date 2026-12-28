<template>
	<div class="ct-drawing">
		<CountryMap v-if="kind === 'regions' && shapes.length > 0" :shapes="shapes" :values="regionValues" :colors="mapColors" />

		<img v-else-if="imageAddress" class="ct-drawing-image" :src="imageAddress" alt="">

		<CountryMap v-else-if="isPlainMap && shapes.length > 0" :shapes="shapes" :values="plainValues" :colors="[palette.medio]" />

		<svg v-else-if="kind === 'figures'" viewBox="0 0 400 120" role="img" :aria-label="slide.Text">
			<g v-for="index in drawing.Count" :key="index" :transform="figurePosition(index, drawing.Count)">
				<circle cx="0" cy="-22" r="10" :fill="figureColor(index)"></circle>
				<path d="M-14 30v-24q0-14 14-14t14 14v24z" :fill="figureColor(index)"></path>
			</g>
		</svg>

		<svg v-else-if="kind === 'repeated'" viewBox="0 0 400 260" role="img" :aria-label="slide.Text">
			<circle v-for="index in drawing.Count" :key="index" :cx="30 + ((index - 1) % 8) * 48" :cy="30 + Math.floor((index - 1) / 8) * 48"
				r="18" :fill="palette.medio"></circle>
		</svg>

		<svg v-else-if="kind === 'bar'" viewBox="0 0 400 80" role="img" :aria-label="slide.Text">
			<rect x="0" y="20" width="400" height="40" rx="10" fill="#ffffff"></rect>
			<rect x="0" y="20" :width="400 * drawing.Ratio" height="40" rx="10" :fill="palette.oscuro"></rect>
		</svg>

		<svg v-else-if="kind === 'columns'" viewBox="0 0 400 240" role="img" :aria-label="slide.Text">
			<g v-for="(column, index) in columns" :key="column.caption">
				<rect :x="column.x" :y="210 - column.height" :width="column.width" :height="column.height" rx="3"
					:fill="column.color" :opacity="column.opacity"><title>{{ column.caption }}: {{ column.value }}</title></rect>
				<text v-if="index % labelStep === 0" :x="column.x + column.width / 2" y="228" text-anchor="middle" class="ct-drawing-label">{{ column.year }}</text>
			</g>
		</svg>

		<div v-else-if="kind === 'names'" class="ct-drawing-names">
			<span v-for="name in drawing.Names" :key="name.Caption" :style="nameStyle(name)">{{ name.Caption }}</span>
		</div>

		<svg v-else-if="kind === 'bands'" viewBox="0 0 400 220" role="img" :aria-label="slide.Text">
			<g v-for="band in bands" :key="band.caption">
				<rect :x="band.x" :y="190 - band.height" :width="band.width" :height="band.height" rx="6" :fill="palette.medio">
					<title>{{ band.caption }}: {{ band.value }}</title></rect>
				<text :x="band.x + band.width / 2" y="210" text-anchor="middle" class="ct-drawing-label">{{ band.caption }}</text>
			</g>
		</svg>

		<div v-else-if="kind === 'pair'" class="ct-drawing-pair">
			<div v-for="item in pair" :key="item.caption">
				<i :style="item.style"></i>
				<strong>{{ item.value }}</strong>
				<span>{{ item.caption }}</span>
			</div>
		</div>

		<svg v-else-if="kind === 'points'" viewBox="-6 -6 412 312" role="img" :aria-label="slide.Text">
			<circle v-for="(point, index) in points" :key="index" :cx="point[0]" :cy="point[1]" r="2.2" :fill="palette.oscuro"></circle>
		</svg>

		<svg v-else-if="kind === 'bubbles'" :viewBox="bubbles.viewBox" role="img" :aria-label="slide.Text">
			<circle v-for="circle in bubbles.circles" :key="circle.row.Id" :cx="circle.x" :cy="circle.y" :r="circle.radius"
				:fill="palette.medio"><title>{{ circle.row.Caption }}: {{ format(circle.row.Value) }}</title></circle>
		</svg>
	</div>
</template>

<script>
import site from '../../classes/site';
import Api from '../../classes/Api';
import { formatNumber } from '../../classes/formats';
import { bubblesOf, projectPoints } from '../../classes/slideShapes';
import CountryMap from '../CountryMap.vue';

let countryShapes = null;

export default {
	name: 'SlideDrawing',
	components: { CountryMap },
	props: {
		slide: { type: Object, required: true },
		palette: { type: Object, required: true },
		// Región elegida en una pregunta.
		selectedId: { type: Number, default: null }
	},
	data() {
		return { shapes: [] };
	},
	computed: {
		drawing() {
			return this.slide.Drawing;
		},
		kind() {
			return this.drawing.Kind;
		},
		imageAddress() {
			const card = this.slide.Card;
			if (this.kind !== 'cover' || !card) {
				return null;
			}
			// Studio usa este dibujo sin la configuración de medios del sitio.
			if (card.Cover && site.media) {
				return site.media.url(card.Cover.Path, card.Cover.Version);
			}
			if (card.Image && site.media) {
				return site.media.url(card.Image);
			}
			if (card.HasImage) {
				return window.host + '/services/works/GetWorkImage?w=' + card.Id;
			}
			return null;
		},
		// Sin imagen propia, una cartografía o delimitación se presenta con el mapa del país.
		isPlainMap() {
			return this.kind === 'boundary' || (this.kind === 'cover' && this.imageAddress === null);
		},
		plainValues() {
			const values = {};
			for (const [id] of this.shapes) {
				values[id] = 1;
			}
			return values;
		},
		regionValues() {
			const values = {};
			for (const row of this.drawing.Rows) {
				if (row.Value !== null && (this.selectedId === null || row.Id === this.selectedId)) {
					values[row.Id] = row.Value;
				}
			}
			return values;
		},
		mapColors() {
			return [this.palette.claro, this.palette.medio, this.palette.oscuro];
		},
		columns() {
			const items = this.drawing.Columns;
			const maximum = Math.max(...items.map((item) => item.Value));
			const width = 400 / items.length;
			return items.map((item, index) => {
				let color = this.palette.claro;
				if (item.Year >= this.drawing.Since) {
					color = this.palette.oscuro;
				}
				let opacity = 1;
				if (this.drawing.IsLastIncomplete && index === items.length - 1) {
					opacity = 0.45;
				}
				return { x: index * width + 2, width: width - 4, height: 180 * item.Value / maximum, color: color, opacity: opacity,
					caption: item.Caption, value: this.format(item.Value), year: item.Year };
			});
		},
		labelStep() {
			return Math.ceil(this.drawing.Columns.length / 7);
		},
		bands() {
			const items = this.drawing.Bands;
			const maximum = Math.max(...items.map((item) => item.Height));
			const hours = items.reduce((sum, item) => sum + (item.Hours || 1), 0);
			let x = 0;
			return items.map((item) => {
				const width = 400 * (item.Hours || 1) / hours;
				const band = { x: x + 3, width: width - 6, height: 170 * item.Height / maximum, caption: item.Caption,
					value: this.format(item.Value) };
				x += width;
				return band;
			});
		},
		pair() {
			const maximum = Math.max(...this.drawing.Values.map((item) => item.Value));
			const colors = [this.palette.claro, this.palette.oscuro];
			return this.drawing.Values.map((item, index) => ({ caption: item.Caption, value: this.format(item.Value),
				style: { height: (150 * item.Value / maximum) + 'px', background: colors[index] } }));
		},
		points() {
			return projectPoints(this.drawing.Points);
		},
		bubbles() {
			return bubblesOf(this.drawing.Rows, 70);
		}
	},
	created() {
		if (this.kind === 'regions' || this.isPlainMap) {
			if (!countryShapes) {
				countryShapes = Api.getCountryShapes();
			}
			countryShapes.then((result) => {
				this.shapes = result.Shapes;
			});
		}
	},
	methods: {
		format(value) {
			return formatNumber(value);
		},
		figurePosition(index, count) {
			return 'translate(' + (400 / count) * (index - 0.5) + ' 60)';
		},
		figureColor(index) {
			if (index <= this.drawing.Highlighted) {
				return this.palette.oscuro;
			}
			return '#ffffff';
		},
		nameStyle(name) {
			if (name.Color) {
				return { borderColor: '#' + name.Color };
			}
			return { borderColor: this.palette.medio };
		}
	}
};
</script>
