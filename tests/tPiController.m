classdef tPiController < matlab.unittest.TestCase
    % 速度 PI 制御の単体テスト。タグは requirements.md の要件ID

    properties (Constant)
        Kp = 0.5
        Ki = 2.0
        Ts = 0.01
        StopTime = 10
    end

    properties (TestParameter)
        model = {'pi_controller', 'speed_control_top'}
    end

    methods (Test, TestTags = {'REQ-PI-001'})
        function outputsProportionalPlusIntegral(testCase, model)
            t = testCase.time();
            [cmd, ~] = testCase.simulate(model, 10*ones(size(t)), true(size(t)));
            integral = min(testCase.Ki * 10 * t, 100);   % 前進オイラー
            expected = min(testCase.Kp * 10 + integral, 100);
            testCase.verifyEqual(double(cmd), expected, AbsTol=1e-2);
        end
    end

    methods (Test, TestTags = {'REQ-PI-002'})
        function limitsOutput(testCase, model)
            t = testCase.time();
            err = 1000 * ones(size(t));
            err(t >= 5) = -1000;
            [cmd, ~] = testCase.simulate(model, err, true(size(t)));
            testCase.verifyGreaterThanOrEqual(cmd, single(0));
            testCase.verifyLessThanOrEqual(cmd, single(100));
            testCase.verifyEqual(cmd(t < 5), single(100*ones(nnz(t < 5), 1)));
            testCase.verifyEqual(cmd(end), single(0));
        end
    end

    methods (Test, TestTags = {'REQ-PI-003'})
        function leavesLimitWhenErrorReverses(testCase, model)
            t = testCase.time();
            err = 1000 * ones(size(t));
            k = find(t >= 5, 1);
            err(k:end) = -10;
            [cmd, ~] = testCase.simulate(model, err, true(size(t)));
            testCase.verifyEqual(cmd(k-1), single(100));
            testCase.verifyEqual(double(cmd(k)), 100 - testCase.Kp*10, AbsTol=1e-2);
        end
    end

    methods (Test, TestTags = {'REQ-PI-004'})
        function disableClearsOutputAndIntegral(testCase, model)
            t = testCase.time();
            enable = t < 2 | t >= 4;
            [cmd, ~] = testCase.simulate(model, 10*ones(size(t)), enable);
            k = find(t >= 4, 1);
            testCase.verifyGreaterThan(cmd(find(t >= 2, 1) - 1), single(20));
            testCase.verifyEqual(cmd(~enable), zeros(nnz(~enable), 1, 'single'));
            testCase.verifyEqual(double(cmd(k)), testCase.Kp*10, AbsTol=1e-2);
        end
    end

    methods (Test, TestTags = {'REQ-PI-005'})
        function runsEvery10ms(testCase, model)
            t = testCase.time();
            [~, time] = testCase.simulate(model, zeros(size(t)), true(size(t)));
            testCase.verifyEqual(time, t, AbsTol=1e-9);
        end
    end

    methods (Access = private)
        function t = time(testCase)
            t = (0:round(testCase.StopTime/testCase.Ts))' * testCase.Ts;
        end

        function [cmd, time] = simulate(testCase, model, err, enable)
            load_system(model);
            t = testCase.time();
            meas = 1000 * ones(size(t));
            ds = Simulink.SimulationData.Dataset;
            ds = ds.addElement(timeseries(single(meas + err), t), 'speed_ref');
            ds = ds.addElement(timeseries(single(meas), t), 'speed_meas');
            ds = ds.addElement(timeseries(logical(enable), t), 'enable');
            in = Simulink.SimulationInput(model);
            in = in.setExternalInput(ds);
            out = sim(in);
            result = out.yout.getElement(1).Values;
            cmd = result.Data(:);
            time = result.Time(:);
        end
    end
end
