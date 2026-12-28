<template>
	<div>
		<invoker ref="invoker"></invoker>
		<p>El sorteo de cada día se hace con la primera visita. Lo que se fije a mano se conserva.</p>
		<div class="fixForm">
			<mp-select label="Lámina aprobada" :list="options" :modelKey="true" v-model="slideId"></mp-select>
			<mp-select label="Día" :list="dayOptions" :modelKey="true" v-model="date"></mp-select>
			<mp-select label="Posición" :list="positionOptions" :modelKey="true" v-model="position"></mp-select>
			<md-button class="md-raised" :disabled="!slideId || !date" @click="fix">Fijar</md-button>
		</div>
		<div v-for="day in days" :key="day.Date" class="day">
			<h3>{{ day.Date }}</h3>
			<md-button @click="clear(day.Date)">Sortear de nuevo</md-button>
			<p v-if="day.Entries.length === 0">Sin sortear.</p>
			<ol v-else>
				<li v-for="entry in day.Entries" :key="entry.Order">
					{{ entry.Text }}
					<em v-if="entry.IsFixed">(fijada)</em>
				</li>
			</ol>
		</div>
	</div>
</template>

<script>
export default {
	name: 'SlideCalendar',
	data() {
		return { days: [], slidesPerDay: 0, options: [], slideId: null, date: null, position: 0 };
	},
	computed: {
		dayOptions() {
			return this.days.map((day) => ({ Id: day.Date, Caption: day.Date }));
		},
		positionOptions() {
			const options = [];
			for (let order = 0; order < this.slidesPerDay; order++) {
				options.push({ Id: order, Caption: String(order + 1) });
			}
			return options;
		}
	},
	mounted() {
		var loc = this;
		this.$refs.invoker.doMessage('Obteniendo láminas', window.Db, window.Db.GetSlides, 'A').then(function (result) {
			loc.options = result.Slides.map((slide) => ({ Id: slide.Id, Caption: slide.Text }));
			loc.load();
		});
	},
	methods: {
		load() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo calendario', window.Db, window.Db.GetSlideCalendar).then(function (result) {
				loc.days = result.Days;
				loc.slidesPerDay = result.SlidesPerDay;
			});
		},
		fix() {
			var loc = this;
			const entry = { date: this.date, order: this.position, slideId: this.slideId };
			this.$refs.invoker.doSave(window.Db, window.Db.FixSlide, entry).then(function () {
				loc.load();
			});
		},
		clear(date) {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.ClearSlideDay, date).then(function () {
				loc.load();
			});
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.fixForm {
		display: grid;
		grid-template-columns: minmax(0, 3fr) minmax(0, 1fr) minmax(0, 1fr) auto;
		gap: 12px;
		align-items: center;
	}

	.day {
		border-top: 1px solid #dddddd;
		padding: 8px 0;
	}
</style>
