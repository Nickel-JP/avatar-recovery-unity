using System;
using System.Linq;
using NUnit.Framework;
using UnityEditor.PackageManager;

internal sealed class NoWorldsTests
{
    [Test]
    public void AvatarOnlyDoesNotActivateWorldEvents()
    {
        var packages = PackageInfo.GetAllRegisteredPackages();
        Assert.IsTrue(packages.Any(p => p.name == "com.vrchat.avatars"));
        Assert.IsFalse(packages.Any(p => p.name == "com.vrchat.worlds"));
        var loaded = AppDomain.CurrentDomain.GetAssemblies();
        Assert.IsFalse(loaded.Any(a => a.GetName().Name == "AvatarRecovery.WorldEvents.Integrated"));
        var main = loaded.Single(a => a.GetName().Name == "EditorTools.AvatarRecovery.Editor");
        Assert.IsTrue(System.IO.File.Exists(System.IO.Path.Combine(packages.Single(p => p.name == "com.nickel-jp.avatar-recovery").resolvedPath,"Editor/AvatarRecovery.WorldEvents.Integrated.dll")));
        Assert.IsFalse(main.GetReferencedAssemblies().Any(n => n.Name.StartsWith("VRC.Udon.", StringComparison.Ordinal)));
    }
}
