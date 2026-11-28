local android = require("android")
local ffi = require("ffi")

local internal_path = android.app.activity.internalDataPath
local Bridge = {
    directory = "/data/zhangyue/logo/custom",
    backup_directory = internal_path ~= nil and ffi.string(internal_path) or nil,
}

local action = "com.szzy.ireader.ink.wallpaper.ACTION_LOCK_SCREEN_WALLPAPER_CHANGED"
local system_ui = "com.szzy.ireader.systemui"

local function checked(jni, value)
    local env = jni.env
    if env[0].ExceptionOccurred(env) ~= nil then
        env[0].ExceptionClear(env)
        error("iReader Android API call failed")
    end
    return value
end

local function withActivity(callback)
    local activity = android.app.activity
    -- Catch inside context() so the launcher always detaches from the JVM.
    local attached, ok, a, b = pcall(android.jni.context, android.jni, activity.vm, function(jni)
        return pcall(callback, jni, activity.clazz)
    end)
    if not attached then return false, ok end
    return ok, a, b
end

local function javaString(jni, value)
    return checked(jni, jni.env[0].NewStringUTF(jni.env, value))
end

function Bridge.readSelection()
    local ok, mode, path = withActivity(function(jni, activity)
        local resolver = checked(jni, jni:callObjectMethod(activity, "getContentResolver", "()Landroid/content/ContentResolver;"))
        local function getSetting(key)
            local value = checked(jni, jni:callStaticObjectMethod("android/provider/Settings$System", "getString",
                "(Landroid/content/ContentResolver;Ljava/lang/String;)Ljava/lang/String;", resolver, javaString(jni, key)))
            return value ~= nil and jni:to_string(value) or false
        end
        return getSetting("wallpaper_lock_screen_info"), getSetting("custom_wallpaper_selected_path")
    end)
    if ok then
        return mode, path
    end
    return nil, nil, mode
end

function Bridge.notifySystem()
    return withActivity(function(jni, activity)
        local env = jni.env
        local class = checked(jni, env[0].FindClass(env, "android/content/Intent"))
        local constructor = checked(jni, env[0].GetMethodID(env, class, "<init>", "(Ljava/lang/String;)V"))
        local intent = checked(jni, env[0].NewObject(env, class, constructor, javaString(jni, action)))
        checked(jni, jni:callObjectMethod(intent, "setPackage", "(Ljava/lang/String;)Landroid/content/Intent;",
            javaString(jni, system_ui)))
        local function putExtra(key, value)
            checked(jni, jni:callObjectMethod(intent, "putExtra", "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;",
                javaString(jni, key), javaString(jni, value)))
        end
        putExtra("extra_wallpaper_type", "CUSTOM")
        putExtra("extra_order_type", "FIXED")
        checked(jni, jni:callVoidMethod(activity, "sendBroadcast", "(Landroid/content/Intent;)V", intent))
    end)
end

return Bridge
