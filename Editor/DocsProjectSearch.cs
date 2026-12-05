using RemObjects.Fire.App;
using RemObjects.Fire.ProjectSystem;

namespace DocsGen.Editor
{
    public delegate void OpenSearchHit(string path, int line, int column, int count);

    class ProjectSearchHit : Node
    {
        public string path;
        public int line = -1, column, count;
    }

    // Fire supplies the results outline. Its usual data source is an IDE solution.
    class ProjectSearchTree : SearchTreeController
    {
        public OpenSearchHit openHit;
        public override bool needsSolution => false;
        protected override bool usesStandaloneSidebarDensity => true;
        protected override SidebarDensity preferredSidebarDensity => SidebarDensity.Comfortable;
        protected override void filterChanged() {}
        public void publish(string title, List<Node> files)
        {
            var root = treeChildAtIndex(0) ofItem(null);
            root.name = title;
            root.suffix = null;
            root.children = files;
            outlineView.reloadData();
            outlineView.expandItem(root);
        }

        protected override bool doSelectNode(Node node) shouldActivate(bool activate) clearForwardNavigationStack(bool clear)
        {
            if (node is ProjectSearchHit hit)
                openHit?.Invoke(hit.path, hit.line, hit.column, hit.count);
            return true;
        }
    }

    public class DocsProjectSearch : NSObject, ISearchViewDelegate
    {
        public FCECanvasCodeSnippet snippet;
        public delegate void ShowResults();
        public ShowResults selectResults;
        private SearchViewController pane;
        private ProjectSearchTree tree;
        private NSScrollView results;
        private NSView content;
        private string root, lastOutput;
        private double lastEdit;
        private string lastPattern;
        private NSRegularExpressionOptions lastOptions;
        private int generation;

        public this(string root, NSView sidebar, NSView content, OpenSearchHit openHit)
        {
            this.root = root;
            this.content = content;
            BroadcastManager.subscribe(this) toBroadcast(SBLSearchManager.NOTIFICATION_SHOW_SEARCH_PANE) block(notification => {
                if (content.window != null && content.window == NSApp.keyWindow)
                    selectResults?.Invoke();
            }) @object(null);
            var bounds = sidebar.bounds;
            results = new NSScrollView withFrame(CGRectMake(0,0,bounds.size.width,bounds.size.height-22));
            results.autoresizingMask = NSAutoresizingMaskOptions.NSViewWidthSizable | NSAutoresizingMaskOptions.NSViewHeightSizable;
            results.hasVerticalScroller = true;
            results.drawsBackground = false;
            var outline = new SolutionOutlineView withFrame(results.bounds);
            var column = new NSTableColumn withIdentifier("Search");
            column.resizingMask = NSTableColumnResizingOptions.AutoresizingMask;
            column.width = results.contentSize.width;
            var cell = new ImageAndTextCell();
            cell.sidebarStyle = true;
            column.dataCell = cell;
            outline.addTableColumn(column);
            outline.outlineTableColumn = column;
            outline.headerView = null;
            outline.backgroundColor = NSColor.clearColor;
            outline.columnAutoresizingStyle = NSTableViewColumnAutoresizingStyle.FirstColumnOnlyAutoresizingStyle;
            outline.autoresizingMask = NSAutoresizingMaskOptions.NSViewWidthSizable;
            results.documentView = outline;
            results.hidden = true;
            sidebar.addSubview(results);
            tree = new ProjectSearchTree();
            tree.openHit = openHit;
            tree.outlineView = outline;
            outline.indentationPerLevel = 14;
            outline.focusRingType = NSFocusRingType.None;
        }

        public bool showingResults => !results.hidden;
        public void setResultsVisible(bool visible)
        {
            results.hidden = !visible;
            if (!visible) { generation++; lastPattern = null; }
        }

        public void showPane()
        {
            if (pane == null)
            {
                pane = new SearchViewController();
                pane.@delegate = this;
                var view = pane.view;
                var bounds = content.superview.bounds;
                var h = view.frame.size.height;
                content.frame = CGRectMake(0,0,bounds.size.width,bounds.size.height-h);
                view.frame = CGRectMake(0,bounds.size.height-h,bounds.size.width,h);
                view.autoresizingMask = NSAutoresizingMaskOptions.NSViewWidthSizable | NSAutoresizingMaskOptions.NSViewMinYMargin;
                content.superview.addSubview(view);
            }
            pane.viewChanged(null);
            pane.focusSearchStringField();
        }

        public void closeSearchPopover(id sender)
        {
            pane?.view.removeFromSuperview();
            pane = null;
            content.frame = content.superview.bounds;
            tabOutAtBottom(null);
        }
        public bool canSearch => snippet != null;
        public bool canReplace => snippet?.canReplace == true;
        public bool canReplaceInSelection => snippet?.canReplaceInSelection == true;
        public void findNext(id sender) { snippet?.findNext(sender); }
        public void findPrevious(id sender) { snippet?.findPrevious(sender); }
        public void findAndReplace(id sender) { snippet?.findAndReplace(sender); }
        public void findAndReplaceAll(id sender) { snippet?.findAndReplaceAll(sender); }
        public void findAndReplaceAllInSelection(id sender) { snippet?.findAndReplaceAllInSelection(sender); }
        public void searchStringChangedTo(string term) {}
        public void findInSolution(id sender) { selectResults?.Invoke(); showPane(); }
        public void tabOutAtTop(id sender) { tabOutAtBottom(sender); }
        public void tabOutAtBottom(id sender) { if (snippet != null) content.window.makeFirstResponder(snippet); }
        public void selectMatch(int line, int column, int count)
        {
            if (snippet == null) return;
            snippet.scrollAndPlaceCursorOnLine(line) column(column);
            snippet.selection = new FBLSelection(line,column,line,column+count);
        }
        public void changeSnippet(FCECanvasCodeSnippet? value)
        {
            snippet = value;
            pane?.viewChanged(null);
        }

        public void refresh(List<TextBuffer!>! buffers, string! outputFolder, bool invalidate)
        {
            if (!showingResults) return;
            var manager = SBLSearchManager.sharedInstance;
            var term = manager.searchString;
            var pattern = manager.searchRegularExpression ? term : NSRegularExpression.escapedPatternForString(term);
            if (manager.searchWholeWordsOnly && length(term) > 0)
                pattern = "(?<!\\w)(?:" + pattern + ")(?!\\w)";
            var options = manager.searchRegularExpression || manager.searchCaseSensitive ? (NSRegularExpressionOptions)0 : NSRegularExpressionOptions.CaseInsensitive;
            var output = Path.Combine(root,outputFolder);
            double edit = 0;
            foreach (var buffer in buffers)
                if (buffer.ChangedAt > edit) edit = buffer.ChangedAt;
            if (!invalidate && pattern == lastPattern && options == lastOptions && edit == lastEdit && output == lastOutput) return;
            lastEdit = edit;
            lastOutput = output;
            lastPattern = pattern;
            lastOptions = options;
            var ticket = ++generation;
            tree.publish(length(term) == 0 ? "Search" : $"Searching for '{term}'",null);
            if (length(term) == 0) return;
            NSError error = null;
            var regex = NSRegularExpression.regularExpressionWithPattern(pattern) options(options) error(ref error);
            if (regex == null) { tree.publish(error.localizedDescription,null); return; }
            var edits = new Dictionary<string,string>();
            foreach (var buffer in buffers)
                if (buffer.Dirty || buffer.Conflict) edits[buffer.Path] = buffer.Source.text;
            SBLDispatch.dispatchAsyncOnSearchThread(() => {
                var files = new List<Node>();
                var enumerator = NSFileManager.defaultManager.enumeratorAtPath(root);
                while (enumerator.nextObject() is NSString relative)
                {
                    if (ticket != generation) return;
                    var path = Path.Combine(root,relative);
                    var name = Path.GetFileName(path);
                    var fileType = enumerator.fileAttributes.objectForKey(NSFileType);
                    if (name.StartsWith(".") || name == "node_modules" || path == output || ProjectFiles.Canonical(path) != path)
                    {
                        if (fileType == NSFileTypeDirectory) enumerator.skipDescendants();
                        continue;
                    }
                    if (fileType != NSFileTypeRegular) continue;
                    using (__autoreleasepool)
                    {
                        var text = edits[path];
                        if (text == null)
                        {
                            NSError readError = null;
                            NSStringEncoding encoding = 0;
                            text = NSString.stringWithContentsOfFile(path) usedEncoding(ref encoding) error(ref readError);
                        }
                        if (text == null || text.Contains("\0")) continue;
                        var hits = new List<Node>();
                        int lineNumber = 0;
                        foreach (string line in text.Replace("\r\n","\n").Replace("\r","\n").Split('\n'))
                        {
                            if (ticket != generation) return;
                            foreach (NSTextCheckingResult match in regex.matchesInString(line) options(0) range(NSMakeRange(0,length(line))))
                            {
                                var hit = new ProjectSearchHit();
                                hit.name = $"{lineNumber+1}:{match.range.location+1}: {line.Trim()}";
                                hit.path = path;
                                hit.line = lineNumber;
                                hit.column = (int)match.range.location;
                                hit.count = (int)match.range.length;
                                hits.Add(hit);
                            }
                            lineNumber++;
                        }
                        if (hits.Count > 0)
                        {
                            var file = new ProjectSearchHit();
                            file.name = relative;
                            file.path = path;
                            file.children = hits;
                            file.image = SBLImageStore.imageNamed("File-Plain");
                            files.Add(file);
                        }
                    }
                }
                files.Sort((a,b) => a.name.CompareInvariantNumeric(b.name));
                SBLDispatch.dispatchAsyncOnUIThread(() => {
                    if (ticket == generation) tree.publish($"Search for '{term}' ({files.Count})",files);
                });
            });
        }

        public void shutdown()
        {
            BroadcastManager.unsubscribe(this);
            generation++;
            tree.openHit = null;
            selectResults = null;
            if (pane != null)
                pane.@delegate = null;
            snippet = null;
        }
    }
}
