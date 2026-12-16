using RemObjects.Fire.Accounts;
using RemObjects.Fire.App;

namespace DocsGen.Editor
{
    public class CodeBotSettings : NSWindowController
    {
        static CodeBotSettings()
        {
            #if DEBUG
            RemObjects.Fire.ProjectSystem.SecureStorage.dontUseKeychain = true;
            #endif
        }

        private static CodeBotSettings controller;
        private const string accountKey = "SpellcheckAccount";
        private static NSUserDefaults defaults => NSUserDefaults.standardUserDefaults;
        private static Guid? overrideID => Guid.TryParse(defaults.stringForKey(accountKey));
        private static Guid? fireID => Guid.TryParse(new NSUserDefaults withSuiteName("com.remobjects.fire").stringForKey("CodeBotAccount"));

        public static AIAccount? selectedAccount => AccountManager.sharedInstance.aiAccountWithID(overrideID ?? fireID);
        private static string modelKey(AIAccount account) => "SpellcheckModel-" + account.id.ToString();
        public static string? modelFor(AIAccount account) => defaults.stringForKey(modelKey(account)) ?? account.model;

        private NSPopUpButton providers, models;
        private NSTextField status;

        public static void migrateEditorDefaults()
        {
            const string marker = "ImportedDocsGenEditorDefaults";
            if (defaults.boolForKey(marker)) return;
            var old = defaults.persistentDomainForName("com.remobjects.docsgen.editor");
            var current = defaults.persistentDomainForName("com.remobjects.docseditor");
            if (old != null) foreach (NSString key in old.allKeys)
                if (current?.objectForKey(key) == null)
                    defaults.setObject(old.objectForKey(key)) forKey(key);
            defaults.setBool(true) forKey(marker);
        }

        public static void openSettings()
        {
            AccountsHost.current = new FireAccountsHost();
            if (controller == null) controller = new CodeBotSettings();
            controller.refresh();
            controller.showWindow(null);
            controller.window.makeKeyAndOrderFront(null);
        }

        private this() : base withWindow(new NSWindow withContentRect(CGRectMake(0,0,520,174))
            styleMask(NSWindowStyleMask.Titled | NSWindowStyleMask.Closable) backing(NSBackingStoreType.Buffered) defer(false))
        {
            window.title = "CodeBot Settings";
            window.center();
            providers = addPopup("Account", 118, __selector(accountChanged:));
            models = addPopup("Model", 82, __selector(modelChanged:));
            status = NSTextField.labelWithString("");
            status.frame = CGRectMake(108,52,386,24);
            window.contentView.addSubview(status);
            var manage = NSButton.buttonWithTitle("Manage Accounts…") target(this) action(__selector(manageAccounts:));
            manage.frame = CGRectMake(104,15,164,32);
            window.contentView.addSubview(manage);
            BroadcastManager.subscribe(this) toBroadcast(AccountManager.NOTIFICATION_ACCOUNTS_CHANGED) block(notification => {
                SBLDispatch.dispatchAsyncOnUIThread(() => { if (window.visible) refresh(); });
            });
        }

        private NSPopUpButton addPopup(string title, double y, SEL action)
        {
            var label = NSTextField.labelWithString(title);
            label.alignment = NSTextAlignment.Right;
            label.frame = CGRectMake(12,y+5,86,20);
            window.contentView.addSubview(label);
            var popup = new NSPopUpButton withFrame(CGRectMake(106,y,388,30)) pullsDown(false);
            popup.target = this;
            popup.action = action;
            window.contentView.addSubview(popup);
            return popup;
        }

        private void refresh()
        {
            CodeBotProviderModelPicker.populateProviderPopup(providers, overrideID, "Use Fire’s Selection");
            refreshModels();
        }

        private void refreshModels()
        {
            var account = selectedAccount;
            CodeBotProviderModelPicker.populateModelOverridePopup(models, account, account?.id,
                account == null ? null : defaults.stringForKey(modelKey(account)));
            status.stringValue = account == null ? "Choose an account or add one below." :
                !account.isProperlySetUp ? "The credential for this account is unavailable in this build." : "";
            if (account == null) models.enabled = false;
        }

        [IBAction] public void accountChanged(id sender)
        {
            var selected = CodeBotProviderModelPicker.selectedProviderID(providers);
            if (selected == null) defaults.removeObjectForKey(accountKey);
            else defaults.setObject(selected.ToString()) forKey(accountKey);
            refreshModels();
        }

        [IBAction] public void modelChanged(id sender)
        {
            var account = selectedAccount;
            if (account == null) return;
            var token = CodeBotProviderModelPicker.selectedModelToken(models);
            var owner = CodeBotProviderModelPicker.selectedProviderID(models);
            if (token != null && owner != null && owner != account.id)
            {
                account = AccountManager.sharedInstance.aiAccountWithID(owner);
                if (account == null) return;
                defaults.setObject(owner.ToString()) forKey(accountKey);
                defaults.setObject(token) forKey(modelKey(account));
                refresh();
                return;
            }
            if (token == null) defaults.removeObjectForKey(modelKey(account));
            else defaults.setObject(token) forKey(modelKey(account));
        }

        [IBAction] public void manageAccounts(id sender)
        {
            new AccountsManagerSheetController().showForWindow(window);
        }
    }
}
