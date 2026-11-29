namespace DocsGen.Editor;

uses AppKit, Foundation;

// The document reading contract must not construct the editor or start a preview.
type
  ProjectWindow = public class(NSWindowController)
  public
    class property ConstructionCount: Integer;
    property ProjectRoot: String;

    constructor(aRoot: String);
    begin
      inherited constructor withWindow(nil);
      ProjectRoot := aRoot;
      ConstructionCount := ConstructionCount+1;
    end;

    method saveDocument(aSender: nullable NSObject);
    begin
    end;
  end;
end.
