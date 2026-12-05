unit StringConstants;

// Строковые константы для мультиязычности

interface

const
  // Названия колонок по умолчанию
  S_COL_TODO = 'ToDo';
  S_COL_WORK = 'Work';
  S_COL_DONE = 'Done';

  // Надписи на элементах управления (если используются не в DFM)
  S_CHECK_TODO = 'Show ToDo';
  S_CHECK_WORK = 'Show Work';
  S_CHECK_DONE = 'Show Done';

  // Сообщения лога
  LOG_MOUSE_DOWN = 'MouseDown at %d,%d';
  LOG_TILE_SELECTED = 'Selected tile ID=%d';
  LOG_TILE_REORDERED = 'Reordered tile ID=%d to col=%d idx=%d';

  // Формат отображения в дереве
  TREE_ITEM_FORMAT = '[%d:%s] %s';

  // Заполнитель при перетаскивании
  PLACEHOLDER_FORMAT = '[%d]';

implementation

end.

