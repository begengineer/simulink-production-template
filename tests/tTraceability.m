classdef tTraceability < matlab.unittest.TestCase
    % 要件IDとテストのタグが、過不足なく対応していることを確認する

    methods (Test)
        function everyRequirementHasTest(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            text = fileread(fullfile(root, 'requirements', 'requirements.md'));
            rows = regexp(text, '^\| (REQ-[A-Z]+-\d+) \|', 'tokens', 'lineanchors');
            ids = unique(string([rows{:}]));
            suite = testsuite(fullfile(root, 'tests', 'tPiController.m'));
            tags = unique(string([suite.Tags]));
            testCase.verifyNotEmpty(ids);
            testCase.verifyEmpty(setdiff(ids, tags), 'テストのない要件があります');
            testCase.verifyEmpty(setdiff(tags, ids), '要件にないタグがあります');
        end
    end
end
