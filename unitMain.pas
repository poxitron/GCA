unit unitMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  System.Types, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.ExtCtrls,
  Winapi.ShellAPI, unitXInput, INIFiles, Vcl.ComCtrls, JvComponentBase, JvTrayIcon, JvAppStorage,
  JvAppIniStorage, Vcl.Menus;

type
  TForm1 = class(TForm)
    Timer: TTimer;
    Edit1: TEdit;
    Label1: TLabel;
    ButtonAdd: TButton;
    ButtonRemove: TButton;
    OpenDialog: TOpenDialog;
    ListBoxApp: TListBox;
    StatusBar1: TStatusBar;
    ButtonKillProcess: TButton;
    JvTrayIcon: TJvTrayIcon;
    PopupMenu1: TPopupMenu;
    Ordenarpornombre1: TMenuItem;
    N1: TMenuItem;
    Seleccionartodo1: TMenuItem;
    Seleccionarninguno1: TMenuItem;
    procedure TimerScan(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure ButtonAddClick(Sender: TObject);
    procedure ButtonRemoveClick(Sender: TObject);
    procedure ButtonKillProcessClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure ListBoxAppDragOver(Sender, Source: TObject; X, Y: Integer;
      State: TDragState; var Accept: Boolean);
    procedure ListBoxAppDragDrop(Sender, Source: TObject; X, Y: Integer);
    procedure PopupClick(Sender: TObject);
  private
    { Private declarations }
    procedure AppMessage(var Msg: TMsg; var Handled: Boolean);
  public
    { Public declarations }
    procedure handleButtonDown(sender:TObject;userIndex:uint32;buttons:word);
  end;

var
  Form1: TForm1;
  INI: TINIFile;
  RutaEjecutable: String;

implementation

{$R *.dfm}

uses
  MyFunctions;

  //Arrastrar y soltar archivos desde Windows
procedure TForm1.AppMessage(var Msg: TMsg; var Handled: Boolean);
var
  QtyDroppedFiles, FileIndex: Integer;
  pDroppedFilename: array[0..255] of Char;
  s: string;
begin
  if Msg.message = WM_DROPFILES then
  begin
    QtyDroppedFiles := DragQueryFile(Msg.wParam, Cardinal(-1), nil, 0);
    try
      for FileIndex := 0 to QtyDroppedFiles - 1 do
      begin
        DragQueryFile(Msg.wParam, FileIndex, @pDroppedFilename, sizeof(pDroppedFilename));
        if Msg.hwnd = ListBoxApp.Handle then
        begin
          //comprueba si es un archivo y, si no es un acceso directo, lo añade
          if FileExists(PChar(@pDroppedFilename)) and not SameText(ExtractFileExt(PChar(@pDroppedFilename)), '.lnk') then
          begin
            ListBoxApp.Items.Add(ExtractFileName(PChar(@pDroppedFilename)));
          end;
          SetLBScrollExt(ListBoxApp);
        end;
      end;
    finally
      DragFinish(Msg.wParam);
      Handled := True;
    end;
  end;
end;

procedure TForm1.ListBoxAppDragDrop(Sender, Source: TObject; X, Y: Integer);
var
  ListBox: TListBox;
  i, TargetIndex: Integer;
  SelectedItems: TStringList;
begin
  Assert(Source = Sender);
  ListBox := Sender as TListBox;
  TargetIndex := ListBox.ItemAtPos(Point(X, Y), False);
  if TargetIndex <> -1 then
  begin
    SelectedItems := TStringList.Create;
    ListBox.Items.BeginUpdate;
    try
      for i := ListBox.Items.Count - 1 downto 0 do
      begin
        if ListBox.Selected[i] then
        begin
          SelectedItems.AddObject(ListBox.Items[i], ListBox.Items.Objects[i]);
          ListBox.Items.Delete(i);
          if i < TargetIndex then
            dec(TargetIndex);
        end;
      end;
      for i := SelectedItems.Count - 1 downto 0 do
      begin
        ListBox.Items.InsertObject(TargetIndex, SelectedItems[i], SelectedItems.Objects[i]);
        ListBox.Selected[TargetIndex] := True;
        inc(TargetIndex);
      end;
    finally
      ListBox.Items.EndUpdate;
    end;
    SelectedItems.Free;
  end;
end;

procedure TForm1.ListBoxAppDragOver(Sender, Source: TObject; X, Y: Integer;
  State: TDragState; var Accept: Boolean);
begin
  Accept := Source = ListBoxApp;
end;


procedure TForm1.PopupClick(Sender: TObject);
var
  i: Integer;
begin
    case (Sender as TMenuItem).Tag of
      1: begin //ordenar por nombre
          ListBoxApp.Sorted := False;
          ListBoxApp.Sorted := True;
          DragAcceptFiles(ListBoxApp.Handle, True);
         end;
      2: begin //seleccionar todo
           for I := 0 to (ListBoxApp.Items.Count - 1) do
             ListBoxApp.Selected[i] := True;
         end;
      3: begin //deseleccionar todo
           for I := 0 to (ListBoxApp.Items.Count - 1) do
             ListBoxApp.Selected[i] := False;
         end;
    end;
end;

procedure TForm1.handleButtonDown(sender:TObject;userIndex:uint32;buttons:word);
var
  i: integer;
begin
  if Edit1.Focused = True then
  begin
    {ButtonPressed := StrToInt(format('%d',[buttons]));
    case ButtonPressed of
      4096 : Edit1.Text := 'A';
      else
      ShowMessage('El botón NO es A');
    end;}
    Edit1.Text := (format('%d',[buttons]));
  end;
  if format('%d',[buttons]) = Edit1.Text then
  begin
    for I := 0 to ListBoxApp.Items.Count -1 do
    begin
      if processExists(ListBoxApp.Items.Strings[i]) then
      KillTask(ListBoxApp.Items.Strings[i]);
    end;
end;

end;

procedure TForm1.TimerScan(Sender: TObject);
begin
  xinput.refresh;
end;


procedure TForm1.ButtonAddClick(Sender: TObject);
var
  i: Integer;
begin
  if OpenDialog.Execute then
  begin
    for i := 0 to OpenDialog.Files.Count - 1 do
    begin
    ListBoxApp.Items.Add(ExtractFileName(OpenDialog.Files[i]));
    end;
  end;
end;

procedure TForm1.ButtonRemoveClick(Sender: TObject);
var
  i: Integer;
begin
  for i := ListBoxApp.Items.Count - 1 downto 0 do
  begin
    if ListBoxApp.Selected[i] then
    begin
      ListBoxApp.Items.Delete(i);
      SetLBScrollExt(ListBoxApp);
    end;
  end;
end;

procedure TForm1.ButtonKillProcessClick(Sender: TObject);
var
  i: integer;
begin
  for I := 0 to ListBoxApp.Items.Count -1 do
  begin
    if processExists(ListBoxApp.Items.Strings[i]) then
      KillTask(ListBoxApp.Items.Strings[i]);
  end;
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  try
    Application.OnMessage := AppMessage;
    DragAcceptFiles(ListBoxApp.Handle, True);
    RutaEjecutable := ExtractFileDir(Application.ExeName);
    INI := TINIFile.Create(RutaEjecutable + '\config.ini');
    Edit1.Text := INI.ReadString('Gamepad', 'Keys', '');
    Form1.Top := INI.ReadInteger('Config', 'Top', Screen.DesktopHeight div 2 - 260);
    Form1.Left := INI.ReadInteger('Config', 'Left', Screen.DesktopWidth div 2 - 250);
    Form1.Width := StrtoInt64Def(INI.ReadString('Config', 'Width', '260'),-1);
    Form1.Height := StrtoInt64Def(INI.ReadString('Config', 'Height', '305'),-1);
    OpenDialog.InitialDir := INI.ReadString('Config', 'LastPath','305');
    ListBoxApp.Items.LoadFromFile(RutaEjecutable + '\apps.txt');
    if (xinputAvailable) then
      begin
        StatusBar1.Panels[0].Text := 'XInput available';
        xinput.onControllerButtonDown:=handleButtonDown;
        Timer.Enabled := true;
      end else
      begin
        StatusBar1.Panels[0].Text := 'XInput not available';
      end;
  finally
    INI.Free;
  end;
end;

procedure TForm1.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  try
    DragAcceptFiles(ListBoxApp.Handle, False);
    INI := TINIFile.Create(RutaEjecutable + '\config.ini');
    INI.WriteString('Gamepad', 'Keys', Edit1.Text);
    INI.WriteInteger('Config', 'Top', Form1.Top);
    INI.WriteInteger('Config', 'Left', Form1.Left);
    INI.WriteInteger('Config', 'Width', Form1.Width);
    INI.WriteInteger('Config', 'Height', Form1.Height);
    INI.WriteString('Config', 'LastPath', ExtractFilePath(OpenDialog.FileName));
    ListBoxApp.Items.SaveToFile(RutaEjecutable + '\apps.txt');
  finally
    INI.Free;
  end;
end;

end.
