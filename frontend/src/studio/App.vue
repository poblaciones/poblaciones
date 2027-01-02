<template>
	<div style="height: 100%">
		<div v-if="user && user.Logged == true" id="app">
			<router-view></router-view>
		</div>
		<invoker ref="invoker" />
	</div>
</template>

<script>
	import Vue from 'vue';
	import authentication from '@/common/js/authentication';
	import err from '@/common/framework/err';

	export default {
		name: 'App',
		data() {
			return {
				user: null
			};
		},
		mounted() {
			this.RegisterErrorHandler();
			authentication.loadHeaderBar(this.LoadData);
		},
		methods: {
			LoadData(data) {
				window.Context.User = data.User;
				window.Context.Configuration = data;
				this.user = data.User;
			},
			RegisterErrorHandler() {
				Vue.config.errorHandler = err.HandleError;
				window.onerror = err.HandleError;
			}
		},
	};
</script>

<style src="@/common/styles/popovers.css"></style>
<style src="@/common/styles/admin/feedback.css"></style>
<style src="@/common/styles/transition.css"></style>
<style src="@/common/styles/admin/vue-material-overrides.css"></style>
<style src="@/common/styles/admin/fields.css"></style>
<style src="@/common/styles/admin/dialogs.css"></style>
<style src="@/common/styles/admin/layout.css"></style>
<style src="@/common/styles/admin/narrow.css"></style>
<style src="@/common/styles/admin/third-party.css"></style>
