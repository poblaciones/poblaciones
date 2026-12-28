<template>
	<div class="slideReview">
		<div class="preview">
			<p class="phrase">
				<span>{{ slide.Parts[0] }}</span>
				<strong>{{ slide.Parts[1] }}</strong>
				<span>{{ slide.Parts[2] }}</span>
			</p>
			<p v-if="slide.Detail" class="soft">{{ slide.Detail }}</p>
			<p class="soft">{{ type.caption }} · {{ slide.Owner }}. {{ type.rule }}</p>
			<p v-if="slide.StatusReason" class="warning">{{ slide.StatusReason }}</p>
			<p v-if="needsText" class="warning">Falta confirmar cómo se dice la variable.</p>
		</div>
		<div class="drawing">
			<slide-drawing :slide="slide" :palette="palette" />
		</div>
		<div class="actions">
			<md-button v-if="slide.Status !== 'A'" class="md-raised md-primary" @click="$emit('approve', slide)">Aprobar</md-button>
			<md-button v-if="slide.Type !== 'presentation'" @click="$emit('edit-text', slide)">Corregir la frase</md-button>
			<md-button v-if="slide.VariableId" @click="$emit('variable-text', slide)">Cómo se dice</md-button>
			<md-button v-if="slide.Status !== 'R'" @click="$emit('reject', slide)">Rechazar</md-button>
		</div>
	</div>
</template>

<script>
import SlideDrawing from '@/content/components/slides/SlideDrawing';
import { paletteOf } from '@/content/classes/palette';
import { SLIDE_TYPES } from './slideRules';

export default {
	name: 'SlideReview',
	components: { SlideDrawing },
	props: {
		slide: { type: Object, required: true }
	},
	computed: {
		type() {
			return SLIDE_TYPES[this.slide.Type];
		},
		palette() {
			let name = 'pizarra';
			if (this.slide.Card && this.slide.Card.Topic) {
				name = this.slide.Card.Topic.Palette;
			}
			return paletteOf(name);
		},
		needsText() {
			return this.slide.VariableId !== null && !this.slide.HasVariableText && this.slide.Type === 'question';
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.slideReview {
		display: grid;
		grid-template-columns: minmax(0, 1fr) 280px;
		gap: 12px 24px;
		background: #ffffff;
		border: 1px solid #dddddd;
		border-radius: 8px;
		padding: 16px;
		margin-bottom: 12px;
	}

	.phrase {
		font-size: 21px;
		line-height: 1.35;
		margin: 0 0 8px;
	}

	.soft {
		color: #5f6b70;
		margin: 4px 0;
	}

	.warning {
		color: #9a4d00;
		margin: 4px 0;
	}

	.actions {
		grid-column: 1 / -1;
		display: flex;
		flex-wrap: wrap;
		gap: 4px;
	}

	.drawing ::v-deep .ct-drawing > svg,
	.drawing ::v-deep .ct-country-map {
		width: 100%;
		height: 170px;
	}

	.drawing ::v-deep .ct-drawing-image {
		max-width: 100%;
		max-height: 170px;
	}

	.drawing ::v-deep .ct-drawing-names {
		display: flex;
		flex-wrap: wrap;
		gap: 4px;
		max-height: 170px;
		overflow: hidden;
		font-size: 12px;
	}

	.drawing ::v-deep .ct-drawing-pair {
		display: flex;
		align-items: flex-end;
		gap: 16px;
		zoom: 0.7;
	}
</style>
