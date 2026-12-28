<template>
	<div>
		<invoker ref="invoker"></invoker>
		<variable-text-popup ref="variablePopup" @completed="loadData"></variable-text-popup>

		<div class="filters">
			<md-button v-for="option in views" :key="option.code" :class="{ 'md-raised md-primary': view === option.code }"
				@click="select(option.code)">{{ option.caption }} {{ countOf(option.code) }}</md-button>
			<span class="spacer"></span>
			<md-button :disabled="progress !== null" @click="proposeAll">Rehacer las propuestas</md-button>
			<md-button @click="createManual">Nueva lámina a mano</md-button>
		</div>
		<p v-if="progress !== null" role="status">Cartografías revisadas: {{ progress.done }} de {{ progress.total }}.</p>

		<slide-calendar v-if="view === 'calendar'"></slide-calendar>
		<template v-else>
			<md-button v-if="view === 'P' && slides.length > 1" @click="approveAll">Aprobar las {{ slides.length }} listadas</md-button>
			<p v-if="slides.length === 0">No hay láminas en esta lista.</p>
			<slide-review v-for="slide in slides" :key="slide.Id" :slide="slide" @approve="approve([$event.Id])"
				@reject="reject" @edit-text="editText" @variable-text="showVariableText"></slide-review>
		</template>
	</div>
</template>

<script>
import SlideReview from './SlideReview';
import SlideCalendar from './SlideCalendar';
import VariableTextPopup from './VariableTextPopup';

export default {
	name: 'Slides',
	components: { SlideReview, SlideCalendar, VariableTextPopup },
	data() {
		return {
			view: 'P',
			views: [
				{ code: 'P', caption: 'Propuestas' },
				{ code: 'A', caption: 'Aprobadas' },
				{ code: 'R', caption: 'Rechazadas' },
				{ code: 'calendar', caption: 'Calendario' }
			],
			slides: [],
			counts: {},
			progress: null
		};
	},
	mounted() {
		this.loadData();
	},
	methods: {
		loadData() {
			if (this.view === 'calendar') {
				return;
			}
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo láminas', window.Db, window.Db.GetSlides, this.view).then(function (result) {
				loc.slides = result.Slides;
				loc.counts = { P: result.Proposed, A: result.Approved, R: result.Rejected };
			});
		},
		countOf(code) {
			if (this.counts[code] === undefined) {
				return '';
			}
			return '(' + this.counts[code] + ')';
		},
		select(code) {
			this.view = code;
			this.slides = [];
			this.loadData();
		},
		approve(slideIds) {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.ApproveSlides, slideIds).then(function () {
				loc.loadData();
			});
		},
		approveAll() {
			if (confirm('¿Aprobar las ' + this.slides.length + ' láminas listadas?')) {
				this.approve(this.slides.map((slide) => slide.Id));
			}
		},
		reject(slide) {
			const reason = prompt('Motivo del rechazo:');
			if (!reason) {
				return;
			}
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.RejectSlide, { id: slide.Id, reason: reason }).then(function () {
				loc.loadData();
			});
		},
		editText(slide) {
			const template = prompt('Frase. Las cifras van entre llaves. Vacía, vuelve a la generada.', slide.Template);
			if (template === null) {
				return;
			}
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.UpdateSlideText, { id: slide.Id, template: template }).then(function () {
				loc.loadData();
			});
		},
		showVariableText(slide) {
			this.$refs.variablePopup.show(slide.VariableId);
		},
		createManual() {
			const workId = prompt('Número de la cartografía (el de su dirección en el mapa):');
			if (!workId) {
				return;
			}
			const text = prompt('Frase (hasta 90 caracteres):');
			if (!text) {
				return;
			}
			const detail = prompt('Detalle (opcional):') || '';
			var loc = this;
			const slide = { workId: Number(workId), text: text, detail: detail };
			this.$refs.invoker.doSave(window.Db, window.Db.CreateManualSlide, slide).then(function () {
				loc.loadData();
			});
		},
		proposeAll() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo cartografías', window.Db, window.Db.GetSlideTargets).then(function (targets) {
				const pending = targets.Works.map((id) => ({ workId: id }))
					.concat(targets.Boundaries.map((id) => ({ boundaryId: id })));
				loc.proposeNext(pending, 0);
			});
		},
		// De a una: cada cartografía lee sus datos y el conjunto puede demorar.
		proposeNext(pending, done) {
			this.progress = { done: done, total: pending.length };
			if (done === pending.length) {
				this.progress = null;
				this.loadData();
				return;
			}
			var loc = this;
			window.Db.ProposeSlides(pending[done]).then(function () {
				loc.proposeNext(pending, done + 1);
			}, function (error) {
				loc.progress = null;
				throw error;
			});
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.filters {
		display: flex;
		flex-wrap: wrap;
		align-items: center;
		margin-bottom: 8px;
	}

	.spacer {
		flex: 1;
	}
</style>
