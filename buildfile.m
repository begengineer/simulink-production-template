function plan = buildfile
% ローカルと CI で共通のビルド定義
plan = buildplan(localfunctions);
plan.DefaultTasks = ["check" "test"];
end

function checkTask(context)
% モデルの基本ルールと、モデリングガイドラインを確認する
root = prepare(context);
models = findModels(fullfile(root, "models"));
if isempty(models)
    disp("モデルがないため、チェックを省略します。");
    return
end
names = cell(1, numel(models));
for k = 1:numel(models)
    load_system(models(k));
    [~, name] = fileparts(models(k));
    names{k} = char(name);
    assert(~isempty(get_param(name, "DataDictionary")), ...
        "%s: データディクショナリを使用していません。", name);
    assert(isa(getActiveConfigSet(name), "Simulink.ConfigSetRef"), ...
        "%s: 共通のコンフィギュレーション設定を参照していません。", name);
    set_param(name, "SimulationCommand", "update");
    fprintf("基本チェック合格: %s\n", name);
end

% ガイドラインの確認には Simulink Check と設定ファイルが必要
config = fullfile(root, "config", "modelAdvisor.json");
if ~license("test", "SL_Verification_Validation") || ~isfile(config)
    message = "ガイドラインチェックは未実施です (Simulink Check または config/modelAdvisor.json がありません)。";
    if getenv("GITHUB_ACTIONS") == "true"
        fprintf("::warning::%s\n", message);
    else
        fprintf("注意: %s\n", message);
    end
    return
end
results = ModelAdvisor.run(names, 'Configuration', char(config));
failed = cellfun(@(r) r.numFail > 0, results);
assert(~any(failed), "ガイドライン違反: %s", strjoin(string(names(failed)), ", "));
end

function testTask(context)
% tests フォルダーのテストを実行し、JUnit 形式で保存する
import matlab.unittest.TestRunner
import matlab.unittest.plugins.XMLPlugin
root = prepare(context);
suite = testsuite(fullfile(root, "tests"), IncludeSubfolders=true);
if isempty(suite)
    assert(isempty(findModels(fullfile(root, "models"))), ...
        "モデルがあるのに、テストがありません。");
    disp("モデルもテストもないため、省略します。");
    return
end
runner = TestRunner.withTextOutput;
runner.addPlugin(XMLPlugin.producingJUnitFormat( ...
    fullfile(root, "results", "test-results.xml")));
assertSuccess(runner.run(suite));
end

function codegenTask(context)
% 最上位モデルからコードを生成する
root = prepare(context);
models = findModels(fullfile(root, "models", "top"));
if isempty(models)
    disp("最上位モデルがないため、コード生成を省略します。");
    return
end
for k = 1:numel(models)
    load_system(models(k));
    [~, name] = fileparts(models(k));
    slbuild(char(name));
end
end

function manifestTask(context)
% 再現に必要なツールの版を記録する
root = prepare(context);
info.matlab = version;
info.computer = computer;
info.products = ver;
info.commit = getenv("GITHUB_SHA");
info.tag = getenv("GITHUB_REF_NAME");
info.created = char(datetime("now", TimeZone="UTC", ...
    Format="yyyy-MM-dd'T'HH:mm:ss'Z'"));
writelines(jsonencode(info, PrettyPrint=true), ...
    fullfile(root, "results", "manifest.json"));
end

function root = prepare(context)
% リリースを照合し、プロジェクトを開いて出力先を用意する
root = string(context.Plan.RootFolder);
expected = strtrim(string(fileread(fullfile(root, "MATLAB_RELEASE"))));
actual = "R" + string(version("-release"));
assert(expected == actual, ...
    "MATLAB のリリースが違います。指定: %s、実行中: %s", expected, actual);
for folder = ["results" "work/cache" "work/codegen"]
    if ~isfolder(fullfile(root, folder))
        mkdir(fullfile(root, folder));
    end
end
assert(~isempty(dir(fullfile(root, "*.prj"))), ...
    "プロジェクトがありません。scripts/setupProject.m を実行してください。");
openProject(root);
Simulink.fileGenControl("set", ...
    "CacheFolder", char(fullfile(root, "work", "cache")), ...
    "CodeGenFolder", char(fullfile(root, "work", "codegen")));
end

function files = findModels(folder)
list = dir(fullfile(folder, "**", "*.slx"));
files = strings(1, numel(list));
for k = 1:numel(list)
    files(k) = fullfile(list(k).folder, list(k).name);
end
end
