// iOS entry point: finds the game data, prepares the writable directory and starts DarkPlaces.
#define SDL_MAIN_HANDLED
#include <SDL.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <glob.h>
#include <TargetConditionals.h>

int Sys_Main(int argc, char *argv[]);

#define PATHSIZE 1024

// First launch only. The engine rewrites config.cfg with the player's own settings afterwards.
static const char defaultconfig[] =
	"exec effects-low.cfg\n"
	"gl_picmip 1\n"                  // S3TC textures are unpacked to RGBA on iPhone GPUs, this saves 75% of the memory
	"menu_mouse_absolute 1\n"        // a tap is an absolute position
	"cl_maxfps 60\n"
	"vid_touchscreen_density 2\n";

static int hasgamedata(const char *basedir)
{
	char pattern[PATHSIZE];
	glob_t found;
	int result;
	snprintf(pattern, sizeof(pattern), "%s/data/xonotic-*data*.pk3", basedir);
	result = glob(pattern, 0, NULL, &found) == 0 && found.gl_pathc > 0;
	globfree(&found);
	return result;
}

static int xonotic_main(int argc, char *argv[])
{
	static const char *const bundledirs[] = {"Xonotic_Xonotic.bundle/GameData", "GameData"};
	static char basedir[PATHSIZE], userdir[PATHSIZE], path[PATHSIZE];
	char *bundle = SDL_GetBasePath();
	const char *home = getenv("HOME");
	char *args[64];
	int numargs = 0, i, found = 0;
	FILE *file;

	snprintf(userdir, sizeof(userdir), "%s/Documents", home ? home : "");
	snprintf(path, sizeof(path), "%s/data", userdir);
	mkdir(path, 0755);

	for (i = 0;i < 2 && !found;i++)
	{
		snprintf(basedir, sizeof(basedir), "%s%s", bundle ? bundle : "", bundledirs[i]);
		found = hasgamedata(basedir);
	}
	SDL_free(bundle);
	if (!found && !hasgamedata(userdir))
	{
		SDL_Init(SDL_INIT_VIDEO);
		SDL_ShowSimpleMessageBox(SDL_MESSAGEBOX_ERROR, "Game data not found",
			"Copy the .pk3 files from the Xonotic release's data folder into Xonotic/data with the Files app, then start the game again.", NULL);
		return 1;
	}

	snprintf(path, sizeof(path), "%s/data/config.cfg", userdir);
	file = fopen(path, "r");
	if (!file && (file = fopen(path, "w")))
		fputs(defaultconfig, file);
	if (file)
		fclose(file);

	args[numargs++] = argv[0];
	args[numargs++] = "-xonotic";
	args[numargs++] = "-basedir";
	args[numargs++] = basedir;
	args[numargs++] = "-userdir";
	args[numargs++] = userdir;
	for (i = 1;i < argc && numargs < 63;i++)
		args[numargs++] = argv[i];
	args[numargs] = NULL;
	return Sys_Main(numargs, args);
}

int main(int argc, char *argv[])
{
	return SDL_UIKitRunApp(argc, argv, xonotic_main);
}
