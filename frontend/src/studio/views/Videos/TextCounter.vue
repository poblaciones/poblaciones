<template>
	<div class="textCounter" :class="{ exceeded: value > limit }">{{ value }} / {{ limit }}{{ unitText }}</div>
</template>

<script>
export default {
	name: 'TextCounter',
	props: {
		value: { type: Number, required: true },
		limit: { type: Number, required: true },
		unit: { type: String, default: '' }
	},
	computed: {
		unitText() {
			if (this.unit === '') {
				return '';
			}
			return ' ' + this.unit;
		}
	}
};
</script>

<style scoped>
.textCounter {
	margin: -14px 0 10px;
	color: #777777;
	font-size: 12px;
	text-align: right;
}

.exceeded {
	color: #c62828;
	font-weight: 700;
}
</style>
