unit ErrorsUnit;

// Централизованная обработка ошибок (логирование, Raise)

interface

uses
  SysUtils;

type
  EKanbanError = class(Exception); // Базовое исключение приложения
  EKanbanInvalidOperation = class(EKanbanError);
  EKanbanOutOfRange = class(EKanbanError);

    // Процедуры для контролируемого возбуждения исключений
procedure RaiseInvalidColumn(Col: Integer);
procedure RaiseInvalidTile(const TileObjName: string);
procedure RaiseKanbanListError(const Msg: string);

// Глобальный обработчик необработанных исключений (устанавливается в MainForm)
procedure GlobalExceptionHandler(Sender: TObject; E: Exception);

implementation

uses
  Windows,
  Forms,
  Dialogs,
  ProjectConstantsUnit,
  CommonTypes;

procedure RaiseInvalidColumn(Col: Integer);
begin
  raise
    EKanbanOutOfRange.CreateFmt('Invalid column index: %d. Allowed range [%d..%d]',
    [Col, C_COL_MIN, C_COL_MAX]);
end;

procedure RaiseInvalidTile(const TileObjName: string);
begin
  raise EKanbanInvalidOperation.Create('Tile object is not valid: '
    + TileObjName);
end;

procedure RaiseKanbanListError(const Msg: string);
begin
  raise EKanbanError.Create('List operation failed: ' + Msg);
end;

procedure GlobalExceptionHandler(Sender: TObject; E: Exception);
begin
    // Логирование ошибки (можно добавить запись в файл)
  MessageBox(0, PChar(E.Message), PChar(APP_NAME + ' - Error'), MB_OK
    or MB_ICONERROR);
    // Здесь можно записать в лог-файл через отдельную процедуру
end;

end.

