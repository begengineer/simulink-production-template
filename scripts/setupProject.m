% MATLAB プロジェクトを作成する (このリポジトリでは実行済み)
root = string(fileparts(fileparts(mfilename("fullpath"))));
assert(isempty(dir(fullfile(root, "*.prj"))), "プロジェクトは作成済みです。");

proj = matlab.project.createProject(Name="SimulinkProduction", Folder=root);

folders = ["requirements" "models/top" "models/components" ...
    "libraries" "data" "tests" "config" "scripts"];
for folder = folders
    target = fullfile(root, folder);
    if ~isfolder(target)
        mkdir(target);
    end
    addFolderIncludingChildFiles(proj, target);
    addPath(proj, target);
end
addFile(proj, fullfile(root, "buildfile.m"));

disp("作成しました。.prj と resources/ をコミットしてください。");
