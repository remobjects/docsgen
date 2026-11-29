namespace DocsGen.Editor
{
    public class FolderLogos
    {
        private class Entry
        {
            public NSDate indexDate;
            public string imagePath;
            public NSDate imageDate;
            public NSImage image;
        }

        private Dictionary<string,Entry> entries = new Dictionary<string,Entry>();
        public int revision { get; private set; }

        private static NSDate modificationDate(string path)
        {
            NSError error = null;
            return NSFileManager.defaultManager.attributesOfItemAtPath(path) error(ref error)?.fileModificationDate;
        }

        private static string logoPath(string index, string root)
        {
            bool first = true;
            string value = null;
            foreach (var line in File.ReadLines(index))
            {
                if (first)
                {
                    if (line.Trim() != "---")
                        break;
                    first = false;
                }
                else if (line.Trim() == "---")
                {
                    if (length(value) == 0 || value.StartsWith("/") || value.Contains(":"))
                        break;
                    var path = ProjectFiles.Canonical(Path.Combine(index.ParentDirectory,value));
                    return ProjectFiles.Inside(path,root) ? path : null;
                }
                else if (line.StartsWith("logo:"))
                {
                    value = line.Substring(5).Trim();
                    if (length(value) >= 2 && (value[0] == '"' || value[0] == '\'') && value[0] == value[value.Length-1])
                        value = value.Substring(1,value.Length-2);
                }
            }
            return null;
        }

        public NSImage? imageFor(string folder, string root)
        {
            var index = Path.Combine(folder,"index.md");
            var date = modificationDate(index);
            var entry = entries[folder];
            if (date == null)
            {
                if (entry != null)
                {
                    entries.Remove(folder);
                    if (entry.image != null)
                        revision++;
                }
                return null;
            }
            if (entry == null || !date.isEqualToDate(entry.indexDate))
            {
                if (entry?.image != null)
                    revision++;
                entry = new Entry();
                entries[folder] = entry;
                entry.indexDate = date;
                if (ProjectFiles.Inside(ProjectFiles.Canonical(index),root))
                    try { entry.imagePath = logoPath(index,root); } catch (Exception) { }
            }
            if (entry.imagePath != null)
            {
                var imageDate = modificationDate(entry.imagePath);
                if (imageDate != entry.imageDate && !(imageDate?.isEqualToDate(entry.imageDate) ?? false))
                {
                    entry.imageDate = imageDate;
                    var image = imageDate != null ? new NSImage withContentsOfFile(entry.imagePath) : null;
                    if (image != null && image.size.width > 0 && image.size.height > 0)
                    {
                        var scale = 16.0 / Math.Max(image.size.width,image.size.height);
                        image.size = NSMakeSize(image.size.width * scale,image.size.height * scale);
                    }
                    entry.image = image;
                    revision++;
                }
            }
            return entry.image;
        }
    }
}
