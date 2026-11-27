const interfaceLanguages = {
  'ru': 'Русский',
  'en': 'English',
  'es': 'Español',
  'zh': '中文',
  'de': 'Deutsch',
  'fr': 'Français'
};
String interfaceLanguage = 'ru';
const labels = <String, List<String>>{
  "Сначала для моего ПК": ["Best fit for my PC", "Primero para mi PC", "优先适合本机", "Passend für meinen PC", "Adaptés à mon PC"],
  "Помещается в видеопамять": ["Fits in VRAM", "Cabe en la VRAM", "可放入显存", "Passt in den Grafikspeicher", "Tient en VRAM"],
  "Помещается в ОЗУ": ["Fits in RAM", "Cabe en la RAM", "可放入内存", "Passt in den Arbeitsspeicher", "Tient en RAM"],
  "Недостаточно данных для оценки": ["Estimate unavailable", "Estimación no disponible", "暂无估算", "Keine Schätzung möglich", "Estimation indisponible"],
  "Ключ и текст таблицы передаются без шифрования.": ["The key and spreadsheet text are sent unencrypted.", "La clave y el texto se envían sin cifrado.", "密钥和表格文本将以明文发送。", "Schlüssel und Tabellentext werden unverschlüsselt übertragen.", "La clé et le texte du tableau sont transmis sans chiffrement."],
  "Требовать HTTPS для удалённых API": ["Require HTTPS for remote APIs", "Exigir HTTPS para API remotas", "远程 API 必须使用 HTTPS", "HTTPS für entfernte APIs verlangen", "Exiger HTTPS pour les API distantes"],
  "HTTP разрешён. При подключении по HTTP ключ и текст передаются без шифрования.": ["HTTP allowed. Over HTTP, keys and text are sent unencrypted.", "HTTP permitido. Por HTTP la clave y el texto se envían sin cifrar.", "已允许 HTTP。密钥和文本将以明文通过 HTTP 传输。", "HTTP erlaubt. Über HTTP werden Schlüssel und Texte unverschlüsselt übertragen.", "HTTP autorisé. En HTTP, les clés et les textes sont transmis sans chiffrement."],
  "Локальные модели могут использовать HTTP на этом компьютере.": ["Local models can use HTTP on this computer.", "Los modelos locales pueden usar HTTP en este equipo.", "此电脑上的本地模型可以使用 HTTP。", "Lokale Modelle können auf diesem Computer HTTP verwenden.", "Les modèles locaux peuvent utiliser HTTP sur cet ordinateur."],
  "Разрешить HTTP для всех пользовательских API? При подключении по HTTP ключ и текст передаются без шифрования.": ["Allow HTTP for all custom APIs? Over HTTP, keys and text are sent unencrypted.", "¿Permitir HTTP para todas las API personalizadas? Por HTTP se transmiten claves y texto sin cifrar.", "允许所有自定义 API 使用 HTTP？通过 HTTP 发送的密钥和文本未经加密。", "HTTP für alle eigenen APIs erlauben? Schlüssel und Texte werden über HTTP unverschlüsselt übertragen.", "Autoriser HTTP pour toutes les API personnalisées ? En HTTP les clés et les textes sont transmis sans chiffrement."],
  "Каталог моделей": ["Model catalog", "Catálogo de modelos", "模型目录", "Modellkatalog", "Catalogue de modèles"],
  "Поиск модели": ["Search models", "Buscar modelos", "搜索模型", "Modelle suchen", "Rechercher un modèle"],
  "Моделей не найдено": ["No models found", "No se encontraron modelos", "未找到模型", "Keine Modelle gefunden", "Aucun modèle trouvé"],
  "API-модели": ["API models", "Modelos API", "API 模型", "API-Modelle", "Modèles API"],
  "Очистить историю API-моделей?": ["Clear API model history?", "¿Borrar el historial de modelos API?", "清除 API 模型历史记录？", "Verlauf der API-Modelle löschen?", "Effacer l’historique des modèles API ?"],
  "Все запросы": ["All requests", "Todas las solicitudes", "全部请求", "Alle Anfragen", "Toutes les requêtes"],
  "Очистить историю локальных моделей?": ["Clear local model history?", "¿Borrar el historial local?", "清除本地模型历史记录？", "Lokalen Modellverlauf löschen?", "Effacer l’historique des modèles locaux ?"],
  "Генерация, токен/с": ["Generation, tokens/s", "Generación, tokens/s", "生成速度（词元/秒）", "Generierung, Token/s", "Génération, jetons/s"],
  "Генерация, с": ["Generation, s", "Generación, s", "生成（秒）", "Generierung, s", "Génération, s"],
  "Обработка входа, с": ["Prompt processing, s", "Procesamiento de entrada, s", "输入处理（秒）", "Eingabe, s", "Traitement de l’entrée, s"],
  "Загрузка модели, с": ["Model load, s", "Carga del modelo, s", "模型加载（秒）", "Modellladen, s", "Chargement du modèle, s"],
  "Общее время, с": ["Total time, s", "Tiempo total, s", "总时间（秒）", "Gesamtzeit, s", "Temps total, s"],

  "Локальные модели": ["Local models", "Modelos locales", "本地模型", "Lokale Modelle", "Modèles locaux"],
  "Добавить GGUF": ["Import GGUF", "Importar GGUF", "导入 GGUF", "GGUF importieren", "Importer un GGUF"],
  "Запустите Ollama и выберите однофайловую модель GGUF. Установленные модели появятся в списке движков.": ["Start Ollama and select a single-file GGUF model. Installed models appear in the engine list.", "Inicie Ollama y elija un modelo GGUF de un solo archivo. Los modelos instalados aparecen en la lista de motores.", "启动 Ollama 并选择单文件 GGUF 模型。已安装模型将显示在引擎列表中。", "Starten Sie Ollama und wählen Sie eine einzelne GGUF-Datei. Installierte Modelle erscheinen in der Engine-Liste.", "Démarrez Ollama et choisissez un modèle GGUF en un seul fichier. Les modèles installés apparaissent dans la liste des moteurs."],
  "Конфигурация ПК": ["Computer hardware", "Hardware del equipo", "电脑配置", "PC-Hardware", "Configuration matérielle"],
  "Проверять память перед запуском": ["Check memory before loading", "Comprobar memoria antes de cargar", "加载前检查内存", "Speicher vor dem Laden prüfen", "Vérifier la mémoire avant le chargement"],
  "Оценка учитывает размер модели и запас памяти. Если памяти мало, запуск блокируется.": ["The estimate includes model size and memory overhead. Loading is blocked when memory is low.", "El cálculo incluye el modelo y un margen de memoria. La carga se bloquea si falta memoria.", "估算包括模型大小和额外内存。内存不足时将阻止加载。", "Die Schätzung berücksichtigt Modellgröße und Speicherreserve. Bei zu wenig Speicher wird das Laden blockiert.", "L’estimation inclut le modèle et une marge mémoire. Le chargement est bloqué si la mémoire est insuffisante."],
  "Размер модели": ["Model size", "Tamaño del modelo", "模型大小", "Modellgröße", "Taille du modèle"],
  "Оценка памяти": ["Estimated memory", "Memoria estimada", "预计内存", "Geschätzter Speicher", "Mémoire estimée"],
  "Памяти достаточно": ["Enough memory", "Memoria suficiente", "内存充足", "Genügend Speicher", "Mémoire suffisante"],
  "Мало свободной памяти": ["Low free memory", "Poca memoria libre", "可用内存不足", "Wenig freier Speicher", "Mémoire disponible faible"],
  "Импорт модели…": ["Importing model…", "Importando modelo…", "正在导入模型…", "Modell wird importiert…", "Importation du modèle…"],
  "Модель добавлена": ["Model added", "Modelo añadido", "模型已添加", "Modell hinzugefügt", "Modèle ajouté"],
  "ГиБ": ["GiB", "GiB", "GiB", "GiB", "Gio"],
  "Выбрать модель": ["Select model", "Seleccionar modelo", "选择模型", "Modell auswählen", "Choisir le modèle"],

  'Изображение': ['Image', 'Imagen', '图片', 'Bild', 'Image'],
  'Изображение недоступно': ['Image unavailable', 'Imagen no disponible', '图片不可用', 'Bild nicht verfügbar', 'Image indisponible'],
  'Сакура': ['Sakura', 'Sakura', '樱花', 'Sakura', 'Sakura'],
  'Классический': ['Classic', 'Clásico', '经典', 'Klassisch', 'Classique'],
  'Включить анимацию': ['Resume animation', 'Reanudar animación', '恢复动画', 'Animation fortsetzen', 'Reprendre l’animation'],
  'Приостановить анимацию': ['Pause animation', 'Pausar animación', '暂停动画', 'Animation pausieren', 'Mettre en pause'],
  "Загружаем список моделей…": [
    "Loading models…",
    "Cargando modelos…",
    "正在加载模型列表…",
    "Modellliste wird geladen…",
    "Chargement des modèles…"
  ],
  "Предпросмотр отключён": ["Preview disabled","Vista previa desactivada","预览已关闭","Vorschau deaktiviert","Aperçu désactivé"],
  "Для большой таблицы предпросмотр отключён. Выберите диапазон строк для перевода. Готовый результат можно скачать.": ["Preview is disabled for this large table. Select a range of rows to translate. You can download the result.", "La vista previa está desactivada para esta tabla grande. Seleccione las filas para traducir y descargue el resultado.", "此大型表格已关闭预览。请选择要翻译的行范围，完成后可下载结果。", "Die Vorschau ist für diese große Tabelle deaktiviert. Wählen Sie einen Zeilenbereich zur Übersetzung und laden Sie das Ergebnis herunter.", "L’aperçu est désactivé pour ce grand tableau. Sélectionnez les lignes à traduire, puis téléchargez le résultat."],
  "Статус API": [
    "API status",
    "Estado de la API",
    "API 状态",
    "API-Status",
    "État de l’API"
  ],
  "Статус недоступен": [
    "Status unavailable",
    "Estado no disponible",
    "状态不可用",
    "Status nicht verfügbar",
    "État indisponible"
  ],
  "Проверяем статус…": [
    "Checking status…",
    "Consultando el estado…",
    "正在查询状态…",
    "Status wird geprüft…",
    "Vérification en cours…"
  ],
  "Ключ сохранён": [
    "Key saved",
    "Clave guardada",
    "密钥已保存",
    "Schlüssel gespeichert",
    "Clé enregistrée"
  ],
  "Ключ из окружения": [
    "Key from environment",
    "Clave del entorno",
    "环境变量中的密钥",
    "Schlüssel aus Umgebung",
    "Clé d’environnement"
  ],
  "Нет сохранённого ключа": [
    "No saved key",
    "Sin clave guardada",
    "无已保存密钥",
    "Kein gespeicherter Schlüssel",
    "Aucune clé enregistrée"
  ],
  "Идёт запрос перевода": [
    "Translation request in progress",
    "Traducción en curso",
    "翻译请求进行中",
    "Übersetzungsanfrage aktiv",
    "Requête de traduction en cours"
  ],
  "Запрос списка моделей": [
    "Fetching model list",
    "Consultando modelos",
    "正在获取模型列表",
    "Modellliste wird abgerufen",
    "Chargement des modèles"
  ],
  "Нет активных запросов": [
    "No active requests",
    "Sin solicitudes activas",
    "没有活动请求",
    "Keine aktiven Anfragen",
    "Aucune requête active"
  ],
  "Запросов перевода за сеанс": [
    "Translation requests this session",
    "Solicitudes de traducción en esta sesión",
    "本次会话翻译请求数",
    "Übersetzungsanfragen dieser Sitzung",
    "Requêtes de traduction de cette session"
  ],
  "Последний запрос завершился ошибкой": [
    "Last request failed",
    "Falló la última solicitud",
    "上次请求失败",
    "Letzte Anfrage fehlgeschlagen",
    "Échec de la dernière requête"
  ],
  "Ключ хранится в личной папке Linux с доступом только для владельца.": [
    "The key is stored in your private Linux user directory.",
    "La clave se guarda en tu carpeta privada de Linux.",
    "密钥保存在 Linux 用户的私有目录中。",
    "Der Schlüssel liegt im privaten Linux-Benutzerverzeichnis.",
    "La clé est conservée dans votre dossier Linux privé."
  ],
  "Для промпта выберите модель в настройках → Статус API": [
    "Choose a model in Settings → API status to use a prompt",
    "Para usar instrucciones, elige un modelo en Ajustes → Estado de la API",
    "请在设置 → API 状态中选择模型以使用提示词",
    "Für Prompts unter Einstellungen → API-Status ein Modell wählen",
    "Pour utiliser des instructions, choisissez un modèle dans Paramètres → État de l’API"
  ],
  "Источник сохранён. Его можно выбрать в списке провайдеров.": [
    "Source saved. Select it in the provider list.",
    "Fuente guardada. Puedes elegirla en la lista de proveedores.",
    "来源已保存，可在提供商列表中选择。",
    "Quelle gespeichert. Sie ist in der Anbieterliste verfügbar.",
    "Source enregistrée. Elle est disponible dans la liste des fournisseurs."
  ],
  "Добавить ключ": [
    "Add key",
    "Añadir clave",
    "添加密钥",
    "Schlüssel hinzufügen",
    "Ajouter une clé"
  ],
  "Логи API": [
    "API logs",
    "Registros de API",
    "API 日志",
    "API-Protokoll",
    "Journal API"
  ],
  "История запросов перевода": [
    "Translation request history",
    "Historial de traducciones",
    "翻译请求历史",
    "Übersetzungsverlauf",
    "Historique des requêtes de traduction"
  ],
  "Токены из ответов источников. Прочерк означает, что источник не сообщил расход.":
      [
    "Token counts come from provider responses. A dash means usage was not reported.",
    "Los tokens proceden del proveedor. Un guion indica que no comunicó el consumo.",
    "令牌数来自提供商响应。破折号表示未报告。",
    "Tokenzahlen stammen vom Anbieter. Ein Strich bedeutet, dass keine Zahl gemeldet wurde.",
    "Les jetons sont indiqués par le fournisseur. Un tiret signale une valeur inconnue."
  ],
  "Здесь появятся запросы, отправленные при переводе.": [
    "Requests sent during translation will appear here.",
    "Aquí aparecerán las solicitudes de traducción.",
    "翻译请求会显示在这里。",
    "Hier erscheinen die gesendeten Übersetzungsanfragen.",
    "Les requêtes de traduction apparaîtront ici."
  ],
  "Время": ["Time", "Hora", "时间", "Zeit", "Heure"],
  "Источник": ["Source", "Fuente", "来源", "Quelle", "Source"],
  "Модель": ["Model", "Modelo", "模型", "Modell", "Modèle"],
  "Вход": ["Input", "Entrada", "输入", "Eingabe", "Entrée"],
  "Выход": ["Output", "Salida", "输出", "Ausgabe", "Sortie"],
  "Всего": ["Total", "Total", "总计", "Gesamt", "Total"],
  "Статус": ["Status", "Estado", "状态", "Status", "État"],
  "Ошибка": ["Error", "Error", "错误", "Fehler", "Erreur"],
  "Обновить": ["Refresh", "Actualizar", "刷新", "Aktualisieren", "Actualiser"],
  "Фон приложения": [
    "App background",
    "Fondo de la aplicación",
    "应用背景",
    "App-Hintergrund",
    "Arrière-plan de l’application"
  ],
  "Оформление": ["Appearance", "Apariencia", "外观", "Darstellung", "Apparence"],
  "Фон с рыбами из букв": [
    "Letterfish background",
    "Fondo con peces de letras",
    "文字鱼背景",
    "Hintergrund mit Buchstabenfischen",
    "Fond avec poissons en lettres"
  ],
  "Анимация фона": [
    "Animate background",
    "Animar el fondo",
    "背景动画",
    "Hintergrund animieren",
    "Animer le fond"
  ],
  "Машинный перевод текста": [
    "Machine translation",
    "Traducción automática",
    "机器翻译",
    "Maschinelle Übersetzung",
    "Traduction automatique"
  ],
  "Доступно языков": [
    "Available languages",
    "Idiomas disponibles",
    "可用语言",
    "Verfügbare Sprachen",
    "Langues disponibles"
  ],
  "Название подключения": [
    "Connection name",
    "Nombre de la conexión",
    "连接名称",
    "Verbindungsname",
    "Nom de la connexion"
  ],
  "Закрыть все черновики": [
    "Close all drafts",
    "Cerrar todos los borradores",
    "关闭所有草稿",
    "Alle Entwürfe schließen",
    "Fermer tous les brouillons"
  ],
  "Закрыть черновик": [
    "Close draft",
    "Cerrar borrador",
    "关闭草稿",
    "Entwurf schließen",
    "Fermer le brouillon"
  ],
  "Формат перевода": [
    "Translation format",
    "Formato de traducción",
    "翻译格式",
    "Übersetzungsformat",
    "Format de traduction"
  ],
  "Режим перевода": [
    "Translation mode",
    "Modo de traducción",
    "翻译模式",
    "Übersetzungsmodus",
    "Mode de traduction"
  ],
  "Один столбец": [
    "One column",
    "Una columna",
    "单列",
    "Eine Spalte",
    "Une colonne"
  ],
  "Зеркальная копия": [
    "Translated copy",
    "Copia traducida",
    "译文副本",
    "Übersetzte Kopie",
    "Copie traduite"
  ],
  "Текст и заголовки переводятся на месте. Для XLSX используется первый лист.":
      [
    "Text and headers are translated in place on the first worksheet.",
    "Se traducen textos y encabezados en su posición en la primera hoja.",
    "在首个工作表的原位置翻译文本和标题。",
    "Texte und Überschriften werden im ersten Blatt an Ort und Stelle übersetzt.",
    "Les textes et en-têtes sont traduits sur place dans la première feuille."
  ],
  "Ссылка на таблицу": [
    "Spreadsheet URL",
    "Enlace a la hoja",
    "电子表格链接",
    "Tabellenlink",
    "Lien du classeur"
  ],
  "Включите Google Sheets API в Google Cloud. Вставьте содержимое JSON клиента OAuth типа Desktop app и войдите в браузере.":
      [
    "Enable the Google Sheets API in Google Cloud. Paste the Desktop app OAuth client JSON and sign in in your browser.",
    "Activa Google Sheets API en Google Cloud. Pega el JSON del cliente OAuth de escritorio e inicia sesión en el navegador.",
    "在 Google Cloud 中启用 Google Sheets API，粘贴桌面应用 OAuth 客户端 JSON 并在浏览器中登录。",
    "Google Sheets API in Google Cloud aktivieren, Desktop-OAuth-JSON einfügen und im Browser anmelden.",
    "Activez Google Sheets API dans Google Cloud, collez le JSON OAuth pour application de bureau et connectez-vous dans le navigateur."
  ],
  "Проверьте JSON клиента OAuth.": [
    "Check the OAuth client JSON.",
    "Revisa el JSON del cliente OAuth.",
    "请检查 OAuth 客户端 JSON。",
    "OAuth-Client-JSON prüfen.",
    "Vérifiez le JSON du client OAuth."
  ],
  "Завершите вход в браузере.": [
    "Finish signing in in your browser.",
    "Completa el acceso en tu navegador.",
    "请在浏览器中完成登录。",
    "Anmeldung im Browser abschließen.",
    "Terminez la connexion dans le navigateur."
  ],
  "Нет доступных листов.": [
    "No worksheets available.",
    "No hay hojas disponibles.",
    "没有可用工作表。",
    "Keine Tabellenblätter verfügbar.",
    "Aucune feuille disponible."
  ],
  "Выберите лист": [
    "Choose a worksheet",
    "Elige una hoja",
    "选择工作表",
    "Tabellenblatt wählen",
    "Choisir une feuille"
  ],
  "Создать переведённый лист в этой Google-таблице?": [
    "Create a translated worksheet in this spreadsheet?",
    "¿Crear una hoja traducida en este documento?",
    "在此电子表格中创建译文工作表？",
    "Übersetztes Blatt in dieser Tabelle erstellen?",
    "Créer une feuille traduite dans ce classeur ?"
  ],
  "Лист сохранён": [
    "Worksheet saved",
    "Hoja guardada",
    "工作表已保存",
    "Blatt gespeichert",
    "Feuille enregistrée"
  ],
  "Сохранить в Google Таблицы": [
    "Save to Google Sheets",
    "Guardar en Google Sheets",
    "保存到 Google 表格",
    "In Google Sheets speichern",
    "Enregistrer dans Google Sheets"
  ],
  "Открыть результат": [
    "Open result",
    "Abrir resultado",
    "打开结果",
    "Ergebnis öffnen",
    "Ouvrir le résultat"
  ],
  "Повторить": ["Retry", "Reintentar", "重试", "Erneut versuchen", "Réessayer"],
  "Обновления": ["Updates", "Actualizaciones", "更新", "Updates", "Mises à jour"],
  "Установленная версия": [
    "Installed version",
    "Versión instalada",
    "已安装版本",
    "Installierte Version",
    "Version installée"
  ],
  "Проверить обновления": [
    "Check for updates",
    "Buscar actualizaciones",
    "检查更新",
    "Nach Updates suchen",
    "Vérifier les mises à jour"
  ],
  "Источник обновлений": [
    "Update feed",
    "Fuente de actualizaciones",
    "更新源",
    "Update-Quelle",
    "Source des mises à jour"
  ],
  "Что нового": ["What's new", "Novedades", "新增内容", "Neuerungen", "Nouveautés"],
  "Доступно обновление": [
    "Update available",
    "Actualización disponible",
    "有可用更新",
    "Update verfügbar",
    "Mise à jour disponible"
  ],
  "Закрыть": ["Close", "Cerrar", "关闭", "Schließen", "Fermer"],
  "Открыть страницу выпуска": [
    "Open release page",
    "Abrir la página de la versión",
    "打开版本页面",
    "Versionsseite öffnen",
    "Ouvrir la page de version"
  ],
  "Показаны новости этой сборки. Для проверки новых версий добавьте адрес источника.":
      [
    "Showing bundled news. Add a feed URL to check for new releases.",
    "Noticias locales. Añade una fuente para buscar versiones nuevas.",
    "正在显示本地新闻。添加更新源以检查新版本。",
    "Lokale Neuigkeiten. Zum Prüfen neuer Versionen eine Quelle hinzufügen.",
    "Actualités locales. Ajoutez une source pour rechercher de nouvelles versions."
  ],
  "Установлена актуальная версия.": [
    "You are up to date.",
    "Tienes la última versión.",
    "已是最新版本。",
    "Die Version ist aktuell.",
    "Votre version est à jour."
  ],
  "Агент": ["Agent", "Agente", "代理", "Agent", "Agent"],
  "Осталось": ["Remaining", "Pendientes", "剩余", "Ausstehend", "Restant"],
  "Убрать агента": [
    "Remove agent",
    "Quitar agente",
    "移除代理",
    "Agent entfernen",
    "Retirer l’agent"
  ],
  "Добавить агента": [
    "Add agent",
    "Añadir agente",
    "添加代理",
    "Agent hinzufügen",
    "Ajouter un agent"
  ],
  "Со строки": [
    "From row",
    "Desde la fila",
    "起始行",
    "Von Zeile",
    "Première ligne"
  ],
  "По строку": [
    "Through row",
    "Hasta la fila",
    "结束行",
    "Bis Zeile",
    "Dernière ligne"
  ],
  "Допустимый диапазон": [
    "Valid range",
    "Rango válido",
    "有效范围",
    "Gültiger Bereich",
    "Plage valide"
  ],
  "Остановить": ["Stop", "Detener", "停止", "Anhalten", "Arrêter"],
  "Язык интерфейса": [
    "Interface language",
    "Idioma de la interfaz",
    "界面语言",
    "Oberflächensprache",
    "Langue de l’interface"
  ],
  "Настройки": ["Settings", "Ajustes", "设置", "Einstellungen", "Paramètres"],
  "Перевод": ["Translation", "Traducción", "译文", "Übersetzung", "Traduction"],
  "Перевод таблицы": [
    "Translate a spreadsheet",
    "Traducir una tabla",
    "翻译表格",
    "Tabelle übersetzen",
    "Traduire un tableau"
  ],
  "Таблица": ["Spreadsheet", "Tabla", "表格", "Tabelle", "Tableau"],
  "Открыть CSV / XLSX": [
    "Open CSV / XLSX",
    "Abrir CSV / XLSX",
    "打开 CSV / XLSX",
    "CSV / XLSX öffnen",
    "Ouvrir un CSV / XLSX"
  ],
  "Закрыть и очистить файл": [
    "Close and clear file",
    "Cerrar y limpiar archivo",
    "关闭并清除文件",
    "Datei schließen und leeren",
    "Fermer et effacer le fichier"
  ],
  "Открыть пример": [
    "Open example",
    "Abrir ejemplo",
    "打开示例",
    "Beispiel öffnen",
    "Ouvrir l’exemple"
  ],
  "Инструкции для перевода": [
    "Translation instructions",
    "Instrucciones de traducción",
    "翻译要求",
    "Übersetzungsanweisungen",
    "Consignes de traduction"
  ],
  "Для промпта выберите ИИ в разделе «Движок перевода»": [
    "Choose an AI translation engine to enter instructions",
    "Elija un motor de IA para añadir instrucciones",
    "选择 AI 翻译引擎以输入要求",
    "Für Anweisungen eine KI auswählen",
    "Choisissez un moteur IA pour saisir des consignes"
  ],
  "Например, используйте «вы» и сохраняйте названия предметов на английском.": [
    "For example, use formal speech and keep item names in English.",
    "Por ejemplo, use un tono formal y conserve los nombres en inglés.",
    "例如：使用敬语，物品名称保留英文。",
    "Zum Beispiel: höfliche Anrede verwenden und Objektnamen auf Englisch belassen.",
    "Par exemple, vouvoyez les personnages et gardez les noms des objets en anglais."
  ],
  "Направление и контекст": [
    "Languages and context",
    "Idiomas y contexto",
    "语言与上下文",
    "Sprachen und Kontext",
    "Langues et contexte"
  ],
  "Исходный столбец": [
    "Source column",
    "Columna de origen",
    "原文列",
    "Quellspalte",
    "Colonne source"
  ],
  "Контекст строки": [
    "Row context",
    "Contexto de la fila",
    "行上下文",
    "Zeilenkontext",
    "Contexte de la ligne"
  ],
  "Без контекста": [
    "No context",
    "Sin contexto",
    "无上下文",
    "Ohne Kontext",
    "Sans contexte"
  ],
  "С языка": [
    "Source language",
    "Idioma de origen",
    "源语言",
    "Ausgangssprache",
    "Langue source"
  ],
  "На язык": [
    "Target language",
    "Idioma de destino",
    "目标语言",
    "Zielsprache",
    "Langue cible"
  ],
  "Движок перевода": [
    "Translation engine",
    "Motor de traducción",
    "翻译引擎",
    "Übersetzungsdienst",
    "Moteur de traduction"
  ],
  "Провайдер": ["Provider", "Proveedor", "服务商", "Anbieter", "Fournisseur"],
  "Имя модели": [
    "Model name",
    "Nombre del modelo",
    "模型名称",
    "Modellname",
    "Nom du modèle"
  ],
  "Готовый перевод реплик примера · без ключа": [
    "Prepared example translations · no key required",
    "Traducciones de ejemplo preparadas · sin clave",
    "示例预设译文 · 无需密钥",
    "Vorübersetztes Beispiel · ohne Schlüssel",
    "Exemple prétraduit · sans clé"
  ],
  "Установленные модели": [
    "Installed models",
    "Modelos instalados",
    "已安装的模型",
    "Installierte Modelle",
    "Modèles installés"
  ],
  "Получить список моделей": [
    "List models",
    "Ver modelos",
    "获取模型列表",
    "Modelle abrufen",
    "Lister les modèles"
  ],
  "Скачать модель": [
    "Download model",
    "Descargar modelo",
    "下载模型",
    "Modell herunterladen",
    "Télécharger le modèle"
  ],
  "Текст и выбранный контекст будут отправлены провайдеру.": [
    "Text and selected context will be sent to the provider.",
    "El texto y el contexto se enviarán al proveedor.",
    "文本和所选上下文将发送给服务商。",
    "Text und ausgewählter Kontext werden an den Anbieter gesendet.",
    "Le texte et le contexte sélectionné seront envoyés au fournisseur."
  ],
  "Предпросмотр": ["Preview", "Vista previa", "预览", "Vorschau", "Aperçu"],
  "Свернуть таблицу": [
    "Collapse table",
    "Contraer tabla",
    "收起表格",
    "Tabelle einklappen",
    "Réduire le tableau"
  ],
  "Показать таблицу целиком": [
    "Show full table",
    "Ver tabla completa",
    "显示完整表格",
    "Ganze Tabelle anzeigen",
    "Afficher le tableau complet"
  ],
  "Ожидает перевода": [
    "Awaiting translation",
    "Pendiente de traducción",
    "等待翻译",
    "Übersetzung ausstehend",
    "En attente de traduction"
  ],
  "Строка": ["Row", "Fila", "行", "Zeile", "Ligne"],
  "Оригинал": ["Original", "Original", "原文", "Original", "Original"],
  "Контекст": ["Context", "Contexto", "上下文", "Kontext", "Contexte"],
  "Назад": ["Previous", "Anterior", "上一页", "Zurück", "Précédent"],
  "Далее": ["Next", "Siguiente", "下一页", "Weiter", "Suivant"],
  "Перевести": ["Translate", "Traducir", "翻译", "Übersetzen", "Traduire"],
  "Продолжить": ["Continue", "Continuar", "继续", "Fortsetzen", "Continuer"],
  "Стоп после строки": [
    "Stop after this row",
    "Detener tras esta fila",
    "完成此行后停止",
    "Nach dieser Zeile stoppen",
    "Arrêter après cette ligne"
  ],
  "Скачать таблицу": [
    "Download spreadsheet",
    "Descargar tabla",
    "下载表格",
    "Tabelle herunterladen",
    "Télécharger le tableau"
  ],
  "Мои источники": [
    "My sources",
    "Mis fuentes",
    "我的服务源",
    "Meine Quellen",
    "Mes sources"
  ],
  "Для API с поддержкой Chat Completions. Вставьте ключ и проверьте адрес получателя.":
      [
    "For Chat Completions APIs. Enter a key and verify the destination address.",
    "Para API de Chat Completions. Introduzca la clave y compruebe el destino.",
    "适用于兼容 Chat Completions 的 API。输入密钥并核对地址。",
    "Für Chat-Completions-APIs. Schlüssel eingeben und Zieladresse prüfen.",
    "Pour les API Chat Completions. Saisissez la clé et vérifiez l’adresse de destination."
  ],
  "Ключ источника": [
    "Source key",
    "Clave de la fuente",
    "服务源密钥",
    "Quellschlüssel",
    "Clé de la source"
  ],
  "Базовый HTTPS URL": [
    "Base HTTPS URL",
    "URL base HTTPS",
    "HTTPS 基础地址",
    "HTTPS-Basis-URL",
    "URL HTTPS de base"
  ],
  "Адрес из документации API": [
    "Address from the API documentation",
    "Dirección de la documentación de la API",
    "API 文档中的地址",
    "Adresse aus der API-Dokumentation",
    "Adresse indiquée dans la documentation API"
  ],
  "Название": ["Name", "Nombre", "名称", "Name", "Nom"],
  "У этого ключа нет однозначного префикса. Введите URL сервиса, который его выдал.":
      [
    "Enter the URL of the service that issued this key.",
    "Introduzca la URL del servicio que emitió esta clave.",
    "请输入签发此密钥的服务地址。",
    "URL des Dienstes eingeben, der den Schlüssel ausgestellt hat.",
    "Saisissez l’URL du service qui a émis cette clé."
  ],
  "Источник сохранён и доступен в разделе «Перевод».": [
    "Source saved and available in Translation.",
    "Fuente guardada y disponible en Traducción.",
    "来源已保存，可在翻译中选择。",
    "Quelle gespeichert und unter Übersetzung verfügbar.",
    "Source enregistrée et disponible dans Traduction."
  ],
  "Добавить источник": [
    "Add source",
    "Añadir fuente",
    "添加服务源",
    "Quelle hinzufügen",
    "Ajouter une source"
  ],
  "Сохранить изменения": [
    "Save changes",
    "Guardar cambios",
    "保存更改",
    "Änderungen speichern",
    "Enregistrer les modifications"
  ],
  "Очистить логи": [
    "Clear logs",
    "Borrar registros",
    "清空日志",
    "Protokoll leeren",
    "Effacer le journal"
  ],
  "Удалить всю историю запросов API?": [
    "Delete the entire API request history?",
    "¿Eliminar todo el historial de solicitudes de API?",
    "删除所有 API 请求记录？",
    "Den gesamten API-Anfrageverlauf löschen?",
    "Supprimer tout l’historique des requêtes API ?"
  ],
  "Отмена": ["Cancel", "Cancelar", "取消", "Abbrechen", "Annuler"],
  "Проверить": ["Check", "Comprobar", "检查", "Prüfen", "Vérifier"],
  "Обновить ключ": [
    "Update key",
    "Actualizar clave",
    "更新密钥",
    "Schlüssel ändern",
    "Mettre à jour la clé"
  ],
  "Удалить": ["Delete", "Eliminar", "删除", "Löschen", "Supprimer"],
  "Кэш очищен.": [
    "Cache cleared.",
    "Caché vaciada.",
    "缓存已清除。",
    "Cache geleert.",
    "Cache vidé."
  ],
  "Настройки сохранены.": [
    "Settings saved.",
    "Ajustes guardados.",
    "设置已保存。",
    "Einstellungen gespeichert.",
    "Paramètres enregistrés."
  ],
  "Подтвердить": ["Confirm", "Confirmar", "确认", "Bestätigen", "Confirmer"],
  "Закрыть таблицу и убрать результаты из окна?": [
    "Close the spreadsheet and clear the results from this window?",
    "¿Cerrar la tabla y quitar los resultados de esta ventana?",
    "关闭表格并清除窗口中的结果？",
    "Tabelle schließen und Ergebnisse im Fenster entfernen?",
    "Fermer le tableau et retirer les résultats de cette fenêtre ?"
  ],
  "Ключи API": [
    "API keys",
    "Claves API",
    "API 密钥",
    "API-Schlüssel",
    "Clés API"
  ],
  "Базовый URL провайдера": [
    "Provider base URL",
    "URL base del proveedor",
    "服务商基础地址",
    "Basis-URL des Anbieters",
    "URL de base du fournisseur"
  ],
  "Новый API-ключ": [
    "New API key",
    "Nueva clave API",
    "新 API 密钥",
    "Neuer API-Schlüssel",
    "Nouvelle clé API"
  ],
  "Передать ключ и текст по HTTP без шифрования?": [
    "Send the key and text over unencrypted HTTP?",
    "¿Enviar la clave y el texto por HTTP sin cifrar?",
    "通过未加密的 HTTP 发送密钥和文本？",
    "Schlüssel und Text unverschlüsselt über HTTP senden?",
    "Envoyer la clé et le texte en HTTP non chiffré ?"
  ],
  "Сохранить ключ": [
    "Save key",
    "Guardar clave",
    "保存密钥",
    "Schlüssel speichern",
    "Enregistrer la clé"
  ],
  "Проверить сохранённое подключение": [
    "Test saved connection",
    "Probar conexión guardada",
    "测试已保存的连接",
    "Gespeicherte Verbindung testen",
    "Tester la connexion enregistrée"
  ],
  "Удалить сохранённый ключ": [
    "Delete saved key",
    "Eliminar clave guardada",
    "删除已保存的密钥",
    "Gespeicherten Schlüssel löschen",
    "Supprimer la clé enregistrée"
  ],
  "Ключ хранится в памяти до остановки приложения.": [
    "The key stays in memory until the app stops.",
    "La clave permanece en memoria hasta cerrar la aplicación.",
    "密钥仅保存在内存中，直至应用停止。",
    "Der Schlüssel bleibt bis zum Beenden im Speicher.",
    "La clé reste en mémoire jusqu’à l’arrêt de l’application."
  ],
  "Ключ хранится на этом компьютере под защитой вашей учётной записи Windows.":
      [
    "The key is protected by your Windows account on this computer.",
    "La cuenta de Windows protege la clave en este equipo.",
    "密钥由本机 Windows 账户保护。",
    "Der Schlüssel wird auf diesem Computer durch Ihr Windows-Konto geschützt.",
    "Votre compte Windows protège la clé sur cet ordinateur."
  ],
  "Память переводов": [
    "Translation memory",
    "Memoria de traducción",
    "翻译记忆",
    "Übersetzungsspeicher",
    "Mémoire de traduction"
  ],
  "Повторно использовать переводы": [
    "Reuse translations",
    "Reutilizar traducciones",
    "复用译文",
    "Übersetzungen wiederverwenden",
    "Réutiliser les traductions"
  ],
  "Учитываются исходный текст, контекст, языки, провайдер и модель.": [
    "Matches use the source text, context, languages, provider and model.",
    "Se comparan el texto, el contexto, los idiomas, el proveedor y el modelo.",
    "按原文、上下文、语言、服务商和模型匹配。",
    "Abgleich nach Text, Kontext, Sprachen, Anbieter und Modell.",
    "Correspondance selon le texte, le contexte, les langues, le fournisseur et le modèle."
  ],
  "Очистить память переводов для всех таблиц?": [
    "Clear translation memory for all spreadsheets?",
    "¿Vaciar la memoria de traducción de todas las tablas?",
    "清除所有表格的翻译记忆？",
    "Übersetzungsspeicher für alle Tabellen leeren?",
    "Vider la mémoire de traduction de tous les tableaux ?"
  ],
  "Новости опубликованы. Ссылка на скачивание появится здесь.": ["Release notes are available. The download link will appear here.", "Las novedades están publicadas. El enlace de descarga aparecerá aquí.", "更新说明已发布。下载链接将显示在这里。", "Die Versionshinweise sind verfügbar. Der Downloadlink erscheint hier.", "Les nouveautés sont publiées. Le lien de téléchargement apparaîtra ici."],
  "Очистить кэш": [
    "Clear cache",
    "Vaciar caché",
    "清除缓存",
    "Cache leeren",
    "Vider le cache"
  ],
  "Предел размера файла — 10 ГБ.": [
    "Maximum file size is 10 GB.",
    "Tamaño máximo: 10 GB.",
    "最大文件大小为 10 GB。",
    "Maximale Dateigröße: 10 GB.",
    "Taille maximale : 10 Go."
  ],
  "Выберите разные языки.": [
    "Choose different languages.",
    "Elija idiomas distintos.",
    "请选择不同的语言。",
    "Verschiedene Sprachen wählen.",
    "Choisissez deux langues différentes."
  ],
  "Перевод завершён.": [
    "Translation complete.",
    "Traducción completada.",
    "翻译完成。",
    "Übersetzung abgeschlossen.",
    "Traduction terminée."
  ],
  "Остановлено. Можно продолжить с этой строки.": [
    "Stopped. Resume from this row.",
    "Detenido. Puede continuar desde esta fila.",
    "已停止，可从此行继续。",
    "Gestoppt. Ab dieser Zeile fortsetzen.",
    "Arrêté. Reprenez à partir de cette ligne."
  ],
  "Файл передан браузеру для скачивания.": [
    "File sent to your browser for download.",
    "Archivo enviado al navegador para su descarga.",
    "已将文件发送到浏览器下载。",
    "Die Datei wurde zum Download an den Browser gesendet.",
    "Fichier transmis au navigateur pour téléchargement."
  ],
  "Установленных моделей пока нет.": [
    "No models installed yet.",
    "Aún no hay modelos instalados.",
    "尚未安装模型。",
    "Noch keine Modelle installiert.",
    "Aucun modèle installé."
  ],
  "Провайдер вернул пустой список. Проверьте доступ или укажите ID вручную.": [
    "No models returned. Check access or enter an ID manually.",
    "No se recibieron modelos. Compruebe el acceso o introduzca el ID.",
    "服务商返回空列表。请检查权限或手动输入模型 ID。",
    "Keine Modelle gefunden. Zugriff prüfen oder ID eingeben.",
    "Aucun modèle reçu. Vérifiez l’accès ou saisissez un ID."
  ],
  "Ollama скачивает модель…": [
    "Ollama is downloading the model…",
    "Ollama está descargando el modelo…",
    "Ollama 正在下载模型…",
    "Ollama lädt das Modell herunter…",
    "Ollama télécharge le modèle…"
  ],
  "Модель скачана.": [
    "Model downloaded.",
    "Modelo descargado.",
    "模型已下载。",
    "Modell heruntergeladen.",
    "Modèle téléchargé."
  ],
  "Учебный пример": ["Demo", "Ejemplo", "教学示例", "Beispiel", "Exemple"],
  "Другой API": ["Custom API", "Otra API", "其他 API", "Andere API", "Autre API"],
  "Модели": ["Models", "Modelos", "模型", "Modelle", "Modèles"],
  "Символов": ["Characters", "Caracteres", "字符数", "Zeichen", "Caractères"],
  "Сохранено переводов": [
    "Saved translations",
    "Traducciones guardadas",
    "已保存译文",
    "Gespeicherte Übersetzungen",
    "Traductions enregistrées"
  ],
  "Готово": ["Completed", "Completadas", "已完成", "Fertig", "Terminé"],
  "из": ["of", "de", "/", "von", "sur"],
  "строк": ["rows", "filas", "行", "Zeilen", "lignes"],
  "доступно моделей": [
    "models available",
    "modelos disponibles",
    "可用模型",
    "verfügbare Modelle",
    "modèles disponibles"
  ],
  "Удалить источник": [
    "Delete source",
    "Eliminar fuente",
    "删除来源",
    "Quelle löschen",
    "Supprimer la source"
  ],
  "и его ключ": [
    "and its key",
    "y su clave",
    "及其密钥",
    "und seinen Schlüssel",
    "et sa clé"
  ],
  "Каталог доступен. Получено моделей": [
    "Catalog available. Models found",
    "Catálogo disponible. Modelos",
    "目录可用。模型数",
    "Katalog verfügbar. Modelle",
    "Catalogue disponible. Modèles"
  ],
  "Локальный сервер недоступен.": [
    "Local server unavailable.",
    "Servidor local no disponible.",
    "本地服务器不可用。",
    "Lokaler Server nicht erreichbar.",
    "Serveur local indisponible."
  ],
  "Ошибка запроса": [
    "Request failed",
    "Error de solicitud",
    "请求失败",
    "Anfrage fehlgeschlagen",
    "Échec de la requête"
  ],
};
const indices = {'en': 0, 'es': 1, 'zh': 2, 'de': 3, 'fr': 4};
String tr(String key) {
  final index = indices[interfaceLanguage];
  return index == null ? key : labels[key]?[index] ?? key;
}
