// Android NDK shell harness for the unmodified ARM64 libraries extracted from an APK.
#include <stdio.h>
typedef struct lua_State lua_State;
extern lua_State *luaL_newstate(void);
extern void luaL_openlibs(lua_State *);
extern int luaL_loadfile(lua_State *, const char *);
extern int lua_pcall(lua_State *, int, int, int);
extern const char *lua_tolstring(lua_State *,int,void *);
extern void lua_close(lua_State *);
int main(void) {
    lua_State *lua = luaL_newstate();
    if (!lua) return 2;
    luaL_openlibs(lua);
    if (luaL_loadfile(lua,"probe.lua") || lua_pcall(lua,0,0,0)) {
        fprintf(stderr,"%s\n",lua_tolstring(lua,-1,0));
        return 1;
    }
    lua_close(lua);
    return 0;
}
