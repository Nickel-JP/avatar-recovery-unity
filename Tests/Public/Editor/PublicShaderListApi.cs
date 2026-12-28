using System;
using System.Collections;
using System.Linq;
using System.Reflection;
using System.Runtime.ExceptionServices;
using System.Text.RegularExpressions;

using UnityEngine;

namespace AvatarRecovery.PublicTests
{
    // 配布DLLに残る画面の入口を呼びます。製品の処理や行データはテスト側で再実装しません。
    internal sealed class PublicShaderListApi : IDisposable
    {
        private const string AssemblyName = "EditorTools.AvatarRecovery.Editor";
        private const string WindowTypeName = "EditorTools.AvatarRecovery.ShaderListViewerWindow";
        private const BindingFlags Flags = BindingFlags.Public | BindingFlags.NonPublic |
            BindingFlags.Instance | BindingFlags.Static | BindingFlags.DeclaredOnly;
        private readonly Type _windowType;
        private ScriptableObject _window;

        internal PublicShaderListApi()
        {
            var assembly = AppDomain.CurrentDomain.GetAssemblies()
                .Single(candidate => candidate.GetName().Name == AssemblyName);
            _windowType = assembly.GetType(WindowTypeName, true);
            _window = ScriptableObject.CreateInstance(_windowType);
        }

        internal IList Rows => (IList)RequireField("_materialRows").GetValue(_window);

        internal void LoadReport(string rootAssetPath)
        {
            Invoke("LoadFromRoot", rootAssetPath);
        }

        internal void SelectAll(bool selected)
        {
            Invoke("SetMaterialRowsSelected", Rows, selected);
        }

        internal void SelectRow(int index)
        {
            // 製品がCSVから読み込んだ行をそのまま選択操作へ渡します。
            var selection = (IList)Activator.CreateInstance(Rows.GetType());
            selection.Add(Rows[index]);
            Invoke("SetMaterialRowsSelected", selection, true);
        }

        internal void UseShaderDefaultForUnknownQueue(bool enabled)
        {
            RequireField("_useShaderDefaultForUnknownQueue").SetValue(_window, enabled);
        }

        internal sealed class ReassignmentSummary
        {
            internal int SuccessCount;
            internal int SkippedCount;
            internal int FailedCount;
            internal int PreservedQueueCount;
            internal int DefaultCount;
        }

        internal ReassignmentSummary Reassign()
        {
            string resultLog = null;
            Application.LogCallback onLog = (message, stackTrace, type) =>
            {
                if (message.Contains("Material Shader 再割り当て結果")) resultLog = message;
            };
            Application.logMessageReceived += onLog;
            try { Invoke("ReassignSelectedMaterialShaders", false); }
            finally { Application.logMessageReceived -= onLog; }
            if (resultLog == null) throw new InvalidOperationException("再割り当ての結果ログがありません。");
            // 内部結果型のフィールド名ではなく、製品が表示する結果件数を検証します。
            var plainLog = Regex.Replace(resultLog, "<[^>]*>", string.Empty);
            return new ReassignmentSummary
            {
                SuccessCount = ReadCount(plainLog, "Succeeded:", "成功", "성공"),
                SkippedCount = ReadCount(plainLog, "Skipped:", "スキップ", "건너뜀", "跳过"),
                FailedCount = ReadCount(plainLog, "Failed:", "失敗", "실패", "失败"),
                PreservedQueueCount = ReadCount(plainLog, "Queue preserved:", "描画順を維持", "렌더 큐 유지", "保留渲染队列"),
                DefaultCount = ReadCount(plainLog, "Shader default:", "既定値で仮置き換え", "셰이더 기본값", "着色器默认值")
            };
        }

        private static int ReadCount(string log, params string[] labels)
        {
            // 各言語の見出しと件数が同じ行に一度だけ出ることを確認します。
            var labelPattern = string.Join("|", labels.Select(Regex.Escape));
            var matches = Regex.Matches(log, @"(?m)^(?:" + labelPattern + @")[ \t]+([0-9]+)[ \t]*\r?$");
            if (matches.Count != 1) throw new InvalidOperationException("結果件数を一意に取得できません: " + labels[0]);
            return int.Parse(matches[0].Groups[1].Value, System.Globalization.CultureInfo.InvariantCulture);
        }

        internal string QueueLabel(int index)
        {
            return (string)Invoke("GetRenderQueueLabel", Rows[index]);
        }

        internal string[] ReadRowStrings(int index)
        {
            // 出力の文字列だけを検査し、行の型名やフィールド名には依存しません。
            var row = Rows[index];
            return row.GetType().GetFields(Flags)
                .Where(field => field.FieldType == typeof(string))
                .Select(field => (string)field.GetValue(row)).ToArray();
        }

        public void Dispose()
        {
            if (_window == null) return;
            UnityEngine.Object.DestroyImmediate(_window);
            _window = null;
        }

        private FieldInfo RequireField(string name)
        {
            var field = _windowType.GetField(name, Flags);
            if (field == null)
                throw new InvalidOperationException("配布版に必要な画面設定がありません: " + name);
            return field;
        }

        private object Invoke(string name, params object[] arguments)
        {
            var candidates = _windowType.GetMethods(Flags).Where(method =>
                method.Name == name && ParametersMatch(method.GetParameters(), arguments)).ToArray();
            if (candidates.Length != 1)
                throw new InvalidOperationException("配布版の呼び出し先を一意に確認できません: " + name);
            try
            {
                return candidates[0].Invoke(candidates[0].IsStatic ? null : _window, arguments);
            }
            catch (TargetInvocationException exception) when (exception.InnerException != null)
            {
                ExceptionDispatchInfo.Capture(exception.InnerException).Throw();
                throw;
            }
        }

        private static bool ParametersMatch(ParameterInfo[] parameters, object[] arguments)
        {
            if (parameters.Length != arguments.Length) return false;
            for (var index = 0; index < parameters.Length; index++)
            {
                if (arguments[index] == null || !parameters[index].ParameterType.IsInstanceOfType(arguments[index]))
                    return false;
            }
            return true;
        }
    }
}
