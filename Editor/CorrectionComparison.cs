using RemObjects.Fire.CodeEditor;

namespace DocsGen.Editor
{
    public static class CorrectionComparison
    {
        public static string? proposedEdit(string! original, string! response)
        {
            var body = response.Replace("\r\n", "\n").Replace("\r", "\n").Trim();
            var originalBody = original.Trim();
            if (length(body) == 0 || length(originalBody) == 0 || body == originalBody)
                return null;

            var start = original.Length - original.TrimStart().Length;
            return original.Substring(0, start) + body + original.Substring(start + originalBody.Length);
        }

        public static FCEComparisonView! create(CGRect frame, string! path, string! original, string! corrected)
        {
            var url = Url.UrlWithFilePath(path);
            var panes = new List<FCEComparisonPaneModel> {
                new FCEComparisonPaneModel withID("current") title("Current File") subtitle(url.LastPathComponent) sourceURL(url) fileType("md") text(original),
                new FCEComparisonPaneModel withID("corrected") title("Proposed Correction") subtitle(url.LastPathComponent) sourceURL(url) fileType("md") text(corrected)
            };
            var view = new FCEComparisonView withFrame(frame) controller(new FCEComparisonController withPanes(panes));
            view.offersWordWrap = true;
            view.wrapsLines = true;
            return view;
        }
    }
}
