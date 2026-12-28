<template>
	<md-dialog v-if="values" class="mp-dialog-md" :md-active.sync="isEditing" :md-click-outside-to-close="false">
		<md-dialog-title>{{ title }}</md-dialog-title>
		<md-dialog-content>
			<div class="md-layout md-gutter">
				<div v-for="field in fields" :key="field.key" class="md-layout-item md-size-50 md-small-size-100">
					<md-checkbox v-if="field.isFlag" v-model="values[field.key]">{{ field.label }}</md-checkbox>
					<md-field v-else>
						<label>{{ field.label }}</label>
						<md-input v-model="values[field.key]"></md-input>
					</md-field>
				</div>
			</div>
		</md-dialog-content>
		<md-dialog-actions>
			<md-button @click="isEditing = false">Cancelar</md-button>
			<md-button class="md-primary" @click="accept">Guardar</md-button>
		</md-dialog-actions>
	</md-dialog>
</template>

<script>
export default {
	name: 'FieldsPopup',
	props: {
		fields: { type: Array, required: true }
	},
	data() {
		return { isEditing: false, values: null, title: '', id: null };
	},
	methods: {
		show(row, title) {
			const values = {};
			for (const field of this.fields) {
				if (field.isFlag) {
					values[field.key] = Boolean(Number(row[field.key]));
				} else if (row[field.key] === null) {
					values[field.key] = '';
				} else {
					values[field.key] = String(row[field.key]);
				}
			}
			this.id = row.Id;
			this.title = title;
			this.values = values;
			this.isEditing = true;
		},
		accept() {
			this.$emit('accept', { id: this.id, fields: this.values });
		},
		close() {
			this.isEditing = false;
		}
	}
};
</script>
