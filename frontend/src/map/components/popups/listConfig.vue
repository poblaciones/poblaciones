<template>
	<Modal :title="heading" ref="dialog" @ok="onSave" @cancel="onCancel" :clickOutsideToClose="false"
				 :showCancel="true" :showOk="true" okText="Guardar" :maxWidth="600" :backgroundColor="backgroundColor">
		<div v-if="settings">
			<div class="lcTabs" role="tablist">
				<button v-for="tab in tabs" :key="tab.key" type="button" role="tab" class="lcTab" :class="{ 'is-active': tab.key === activeTab }"
								:aria-selected="$ariaPressed(tab.key === activeTab)" @click="activeTab = tab.key">
					{{ tab.label }}
				</button>
			</div>

			<div v-if="activeTab === 'general'" class="lcPanel" role="tabpanel">
				<div class="fld">
					<label class="fld-label" for="listName">Nombre</label>
					<div class="fld-value">
						<input id="listName" type="text" ref="name" v-model="settings.Name" maxlength="80">
					</div>
				</div>

				<div class="fld">
					<span class="fld-label">Color</span>
					<div class="fld-value">
						<div class="lcColors" role="radiogroup" aria-label="Color de la lista">
							<button v-for="color in colors" :key="color" type="button" role="radio" class="lcColor"
											:class="{ 'is-selected': color === settings.Color }" :style="{ background: color }"
											:aria-checked="$ariaPressed(color === settings.Color)" :aria-label="'Color ' + color" @click="settings.SetColor(color)" />
						</div>
					</div>
				</div>

				<div class="fld">
					<span class="fld-label">Tipo de elemento</span>
					<div class="fld-value">
						<span v-if="settings.typeLocked" class="lcTypeLabel">
							<i :class="typeIcon" aria-hidden="true" />
							{{ typeName }}
						</span>
						<select v-else aria-label="Tipo de elemento" :value="settings.Type" @change="settings.SetType($event.target.value)">
							<option v-for="type in typeOptions" :key="type.key" :value="type.key">{{ type.label }}</option>
						</select>
					</div>
				</div>

				<div v-if="!settings.isNew" class="fld">
					<span class="fld-label">Cartografía base</span>
					<div class="fld-value">
						<div class="lcInline">
							<span v-if="settings.WorkId" class="lcWork">
								<span class="lcWorkName">{{ workCaption }}</span>
								<button type="button" class="mp-icon-btn mp-icon-btn--sm mp-icon-btn--ghost" title="Quitar la cartografía base"
												aria-label="Quitar la cartografía base" @click="settings.ClearWork()">
									<i class="fas fa-times" />
								</button>
							</span>
							<span v-else class="lcWorkNone">Ninguna</span>
							<button v-if="canSetCurrentWork" type="button" class="mp-btn mp-btn--sm" @click="settings.SetWork(currentWork)">Establecer actual</button>
						</div>
						<div class="lcHint">Al elegir la lista, el visor abre su cartografía base. Sin cartografía base, la lista se muestra sobre la cartografía abierta.</div>
					</div>
				</div>
			</div>

			<div v-if="activeTab === 'permissions'" class="lcPanel" role="tabpanel">
				<div class="lcInvite">
					<input type="text" v-model="newPermissionEmail" aria-label="Correo electrónico" placeholder="Correo electrónico" @keyup.enter="addPermission">
					<select class="lcRoleColumn" v-model="newPermissionRole" aria-label="Nivel de acceso de la persona a agregar" :title="newPermissionRoleDescription">
						<option v-for="role in roles" :key="role.key" :value="role.key" :title="role.description">{{ role.label }}</option>
					</select>
					<button type="button" class="mp-btn lcAddButton" @click="addPermission">Agregar</button>
				</div>
				<div v-if="permissionError" class="lcError" role="alert">{{ permissionError }}</div>

				<div class="lcCaption">Personas con acceso</div>
				<div class="lcPermissions">
					<div v-if="settings.Owner" class="lcPermission">
						<span class="lcPermissionName">{{ permissionCaption(settings.Owner) }}</span>
						<span class="lcRoleColumn lcOwnerRole">Titular, administra</span>
						<span class="lcRemoveColumn" />
					</div>
					<div v-for="permission in settings.Permissions" :key="permission.Identifier" class="lcPermission">
						<span class="lcPermissionName">{{ permissionCaption(permission) }}</span>
						<select class="lcRoleColumn" :value="permission.Role" :aria-label="'Nivel de acceso de ' + permission.Name" @change="settings.SetRole(permission.Identifier, $event.target.value)">
							<option v-for="role in roles" :key="role.key" :value="role.key">{{ role.label }}</option>
						</select>
						<span class="lcRemoveColumn">
							<button type="button" class="mp-icon-btn mp-icon-btn--ghost" :title="'Quitar a ' + permission.Name" :aria-label="'Quitar a ' + permission.Name" @click="settings.RemovePermission(permission.Identifier)">
								<i class="fas fa-times" />
							</button>
						</span>
					</div>
					<div v-if="!settings.Owner && settings.Permissions.length === 0" class="lcEmpty">La lista todavía no se compartió con nadie.</div>
				</div>
			</div>

			<div v-if="showErrors && errors.length > 0" class="lcError" role="alert">{{ errors.join(' ') }}</div>
		</div>
	</Modal>
</template>

<script>
	import Modal from '@/map/components/popups/modal';
	import AnnotationListSettings from '@/map/classes/AnnotationListSettings';
	import AnnotationTypes from '@/map/classes/AnnotationTypes';

	// Alta y edición de una lista de anotaciones, con dos solapas: General y Permisos.
	export default {
		name: 'listConfig',
		props: [
			'backgroundColor'
		],
		components: {
			Modal
		},
		data() {
			return {
				settings: null,
				currentWork: null,
				activeTab: 'general',
				newPermissionEmail: '',
				newPermissionRole: 'view',
				permissionError: '',
				showErrors: false,
				heading: 'Editar lista',
				closePromise: null
			};
		},
		computed: {
			tabs() {
				return [
					{ key: 'general', label: 'General' },
					{ key: 'permissions', label: 'Permisos' }
				];
			},
			typeOptions() {
				return AnnotationTypes.ORDER.map(function (type) {
					return { key: type, label: AnnotationTypes.PLURALS[type] };
				});
			},
			typeName() {
				return AnnotationTypes.PLURALS[this.settings.Type];
			},
			typeIcon() {
				return AnnotationTypes.ICONS[this.settings.Type];
			},
			colors() {
				return AnnotationTypes.COLOR_CHOICES;
			},
			workCaption() {
				if (this.settings.WorkName) {
					return this.settings.WorkName;
				}
				return 'Cartografía no disponible';
			},
			canSetCurrentWork() {
				return this.currentWork !== null && this.settings.WorkId !== this.currentWork.Id;
			},
			roles() {
				return AnnotationListSettings.INVITE_ROLES.map(function (role) {
					return { key: role, label: AnnotationListSettings.INVITE_ROLE_LABELS[role], description: AnnotationListSettings.INVITE_ROLE_DESCRIPTIONS[role] };
				});
			},
			newPermissionRoleDescription() {
				return AnnotationListSettings.INVITE_ROLE_DESCRIPTIONS[this.newPermissionRole];
			},
			errors() {
				return this.settings.Errors();
			}
		},
		methods: {
			// options: list (con Name, Type, Color, WorkId, WorkName, Permissions y Owner; null para una lista nueva),
			// currentWork ({ Id, Name } de la cartografía abierta, o null) y settings (ver AnnotationListSettings).
			// La promesa se resuelve con el resultado al guardar y con null al cancelar.
			show(options) {
				var loc = this;
				this.settings = new AnnotationListSettings(options.list, options.settings);
				this.currentWork = options.currentWork || null;
				this.heading = 'Editar lista';
				if (this.settings.isNew) {
					this.heading = 'Nueva lista';
				}
				this.activeTab = 'general';
				this.newPermissionEmail = '';
				this.newPermissionRole = 'view';
				this.permissionError = '';
				this.showErrors = false;
				this.$refs.dialog.show();
				setTimeout(function () {
					if (loc.$refs.name) {
						loc.$refs.name.focus();
						loc.$refs.name.select();
					}
				}, 100);
				return new Promise(function (resolve) {
					loc.closePromise = resolve;
				});
			},
			permissionCaption(permission) {
				if (permission.Name && permission.Name !== permission.Identifier) {
					return permission.Name + ' (' + permission.Identifier + ')';
				}
				return permission.Identifier;
			},
			addPermission() {
				var result = this.settings.AddPermission(this.newPermissionEmail, this.newPermissionRole);
				this.permissionError = result.Error;
				if (result.Ok) {
					this.newPermissionEmail = '';
				}
			},
			onSave() {
				if (!this.settings.IsValid()) {
					this.showErrors = true;
					this.activeTab = 'general';
					return;
				}
				this.closePromise(this.settings.Result());
				this.$refs.dialog.close();
			},
			onCancel() {
				this.closePromise(null);
				this.$refs.dialog.close();
			}
		}
	};
</script>

<style scoped>
	.lcTabs { display: flex; gap: 2px; margin-bottom: 12px; border-bottom: 1px solid var(--mp-outline-soft); }
	.lcTab { padding: 9px 12px; border: 0; border-bottom: 2px solid transparent; background: none; color: var(--mp-text-muted); }
	.lcTab.is-active { border-bottom-color: var(--mp-selection-strong); color: var(--mp-text); font-weight: 600; }
	.lcPanel { min-height: 180px; }
	.lcHint { margin-top: 4px; color: var(--mp-text-faint); font-size: 12px; line-height: 1.4; }
	.lcError { margin-top: 6px; color: #a3302a; font-size: 12px; }
	.lcInline { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; }
	.lcColors { display: flex; flex-wrap: wrap; gap: 8px; }
	.lcColor { display: inline-block; flex: none; width: 24px; height: 24px; padding: 0; border: 2px solid #fff; border-radius: 12px; }
	.lcColor.is-selected { box-shadow: 0 0 0 1px #7d7d7d; }
	.lcTypeLabel { display: inline-flex; align-items: center; gap: 6px; padding: 3px 10px; border: 1px solid var(--mp-outline); border-radius: 14px; color: var(--mp-text); }
	.lcTypeLabel i { color: var(--mp-text-muted); }
	.lcWork { display: inline-flex; align-items: center; gap: 2px; padding: 2px 2px 2px 10px; border: 1px solid var(--mp-outline); border-radius: 14px; }
	.lcWorkName { max-width: 300px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
	.lcWorkNone { color: var(--mp-text-muted); }
	.lcInvite { display: flex; align-items: center; gap: 8px; }
	.lcInvite input { flex: 1; min-width: 0; }
	.lcRoleColumn { flex: none; width: 160px; }
	.lcRemoveColumn { display: flex; flex: none; justify-content: center; width: 64px; }
	.lcAddButton { flex: none; width: 64px; }
	.lcCaption { margin: 16px 0 6px; color: var(--mp-text-muted); font-size: 12px; font-weight: 600; }
	.lcPermissions { border: 1px solid var(--mp-outline-soft); border-radius: var(--mp-radius-md); }
	.lcPermission { display: flex; align-items: center; gap: 8px; min-height: 40px; padding: 4px 0 4px 12px; border-bottom: 1px solid var(--mp-outline-soft); }
	.lcPermission:last-child { border-bottom: 0; }
	.lcPermissionName { flex: 1; min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
	.lcOwnerRole { padding: 0 10px; box-sizing: border-box; color: var(--mp-text-muted); }
	.lcEmpty { padding: 12px; color: var(--mp-text-muted); }
	.fld-value input[type=text],
	.fld-value > select,
	.lcInvite input,
	.lcInvite select,
	.lcPermission select {
		box-sizing: border-box;
		padding: 6px 10px;
		border: 1px solid var(--mp-outline);
		border-radius: var(--mp-radius-md);
		font: inherit;
	}
	.fld-value input[type=text] {
		width: 100%;
	}
</style>
