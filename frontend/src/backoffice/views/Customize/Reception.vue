<template>
	<div class="md-layout md-gutter">
		<div class="md-layout-item md-size-100">
			<invoker ref="invoker"></invoker>
			<md-card>
				<md-card-header>
					<div class="md-title">
						Recepción
					</div>
				</md-card-header>
				<md-card-content v-if="Policy">
					<p>
						Permite que quienes visitan la cartografía, con o sin cuenta, envíen elementos al buzón de la cartografía
						desde el botón «Comentar» del visor. Quienes administran la cartografía los revisan desde el mismo botón.
						Los cambios rigen de inmediato, sin necesidad de publicar.
					</p>
					<md-switch v-model="Policy.Enabled" :disabled="!canAdmin" class="md-primary" @change="save">
						Habilitar recepción
					</md-switch>

					<div class="receptionBlock">
						<div class="receptionTitle">Tipos habilitados</div>
						<div v-for="option in typeOptions" :key="option.Key">
							<md-switch v-model="Policy.Types" :value="option.Key" :disabled="!canAdmin" class="md-primary" @change="save">
								{{ option.Label }}
							</md-switch>
						</div>
						<div v-if="typesError" class="receptionError" role="alert">{{ typesError }}</div>
					</div>

					<div class="receptionBlock">
						<md-switch v-model="Policy.NotifyByEmail" :disabled="!canAdmin" class="md-primary" @change="save">
							Aviso por correo
						</md-switch>
						<div class="receptionHint">
							Llega un correo a quienes administran la cartografía por cada elemento recibido.
						</div>
					</div>
				</md-card-content>
			</md-card>
		</div>
	</div>
</template>

<script>
const TYPE_OPTIONS = [
	{ Key: 'COMMENT', Label: 'Comentarios' },
	{ Key: 'MARKER', Label: 'Marcadores' },
	{ Key: 'LINE', Label: 'Líneas' },
	{ Key: 'POLYGON', Label: 'Zonas' }
];

const NO_TYPES_MESSAGE = 'Los cambios no se guardaron: para recibir elementos debe haber al menos un tipo habilitado.';

export default {
	name: 'Reception',
	data() {
		return {
			Policy: null,
			typesError: ''
		};
	},
	computed: {
		Work() {
			return window.Context.CurrentWork;
		},
		canAdmin() {
			return this.Work.CanAdmin();
		},
		typeOptions() {
			return TYPE_OPTIONS;
		}
	},
	mounted() {
		this.load();
	},
	methods: {
		load() {
			var loc = this;
			return this.$refs.invoker.doMessage('Consultando la recepción', this.Work, this.Work.GetReception).then(function (policy) {
				loc.Policy = policy;
			});
		},
		hasNoTypes() {
			return this.Policy.Enabled && this.Policy.Types.length === 0;
		},
		save() {
			if (this.hasNoTypes()) {
				this.typesError = NO_TYPES_MESSAGE;
				return Promise.resolve();
			}
			this.typesError = '';
			return this.$refs.invoker.doSave(this.Work, this.Work.UpdateReception, this.Policy);
		}
	}
};
</script>

<style scoped>
	.receptionBlock { margin-top: 12px; }
	.receptionTitle { font-weight: 500; }
	.receptionHint { color: rgba(0, 0, 0, .54); font-size: 13px; }
	.receptionError { color: #a3302a; font-size: 13px; }
</style>
