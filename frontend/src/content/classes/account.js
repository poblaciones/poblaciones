const ADMINISTRATOR_PRIVILEGES = ['A', 'E', 'L'];

export function isAdministrator(account) {
	return Boolean(account && account.User && account.User.Logged && ADMINISTRATOR_PRIVILEGES.includes(account.User.Privileges));
}
