![](./logo.png)

[![Github Actions](https://github.com/CarGuo/gsy_github_app_flutter/workflows/CI/badge.svg)](https://github.com/CarGuo/gsy_github_app_flutter/actions)
[![GitHub stars](https://img.shields.io/github/stars/CarGuo/GSYGithubAppFlutter.svg)](https://github.com/CarGuo/GSYGithubAppFlutter/stargazers)
[![GitHub forks](https://img.shields.io/github/forks/CarGuo/GSYGithubAppFlutter.svg)](https://github.com/CarGuo/GSYGithubAppFlutter/network)
[![GitHub issues](https://img.shields.io/github/issues/CarGuo/GSYGithubAppFlutter.svg)](https://github.com/CarGuo/GSYGithubAppFlutter/issues)
[![GitHub license](https://img.shields.io/github/license/CarGuo/GSYGithubAppFlutter.svg)](https://github.com/CarGuo/GSYGithubAppFlutter/blob/master/LICENSE)
[![star](https://gitcode.com/ZuoYueLiang/gsy_github_app_flutter/star/badge.svg)](https://gitcode.com/ZuoYueLiang/gsy_github_app_flutter)

### [Chinese Readme](https://github.com/CarGuo/GSYGithubAppFlutter/blob/master/README.md)


## A cross-platform open source Github client App, offering richer features and better experience. Designed for better daily management and maintenance of your personal Github account, providing a more convenient driving experience～～Σ(￣。￣ﾉ)ﾉ. The project involves various common widgets, networking, databases, design patterns, theme switching, multi-language support, state management (Redux, Riverpod, Provider), and more. During the development and learning process, it provides rich comparisons with equivalent implementations:


* ### Same Weex version ( https://github.com/CarGuo/GSYGithubAppWeex )
* ### Same ReactNative version ( https://github.com/CarGuo/GSYGithubApp )
* ### Same Android Kotlin View version ( https://github.com/CarGuo/GSYGithubAppKotlin )
* ### Same Android Compose version ( https://github.com/CarGuo/GSYGithubAppCompose )
* ### Same Compose Multiplatform version ( https://github.com/CarGuo/GSYGithubAppCMP )

* ### Simple Flutter standalone learning project ( https://github.com/CarGuo/gsy_flutter_demo )



## Related Articles

- ## [Flutter Series Articles Column](https://juejin.cn/column/6960546078202527774)

----
- ## [Flutter Simple Learning Demo Project](https://github.com/CarGuo/gsy_flutter_demo)
- ## [Flutter Complete Development Practical Detailed Gitbook Preview Download](https://github.com/CarGuo/gsy_flutter_book)
- ## [For all running issues please click here](https://github.com/CarGuo/gsy_github_app_flutter/issues/13)

* ### GSY's old book: [《Flutter Development in Action》](https://item.jd.com/12883054.html) is available: [JD.com](https://item.jd.com/12883054.html) / [Dangdang](http://product.dangdang.com/28558519.html) / E-book [JD Reading](https://e.jd.com/30624414.html) and [Kindle](https://www.amazon.cn/dp/B08BHQ4TKK/ref=sr_1_5?__mk_zh_CN=亚马逊网站&keywords=flutter&qid=1593498531&s=digital-text&sr=1-5)

- ### [If cloning is too slow or if images don't display, you can try downloading from the Gitee address](https://gitee.com/CarGuo/GSYGithubAppFlutter)



-----

## Important Notes

> **Since this is primarily a learning and demonstration project, it includes various patterns, libraries, UIs, etc. Please don't mind the diversity**
> 
> 0. Global state management currently has multiple modes, including Provider, Redux, Riverpod, etc.
> 
> 1. TrendPage: Currently uses pure riverpod state management for demonstration
>
> 2. Provider: Currently used in RepositoryDetailPage
>
> 3. Redux: Currently demonstrated for global login and user information.
> 
> 4. riverpod: Currently used to manage global grayscale and multi-language.
>
> 5. Repos and other requests demonstrate graphQL
> 
> 6. Redux: Currently demonstrated for global login and user information.
> 
> 7. Signals: Currently used for in-page state management in NotifyPage, RepositoryDetailFileListPage
> 
> **There are multiple list displays, including:**
> 
> 1. **gsy_pull_load_widget.dart.dart**
> `Used in common_list_page.dart, etc., paired with gsy_list_state.dart`
>
> 2. **gsy_pull_new_load_widget.dart.dart**
> `Used in dynamic_page.dart, etc., paired with gsy_bloc_list_state.dart`
> `Supports both iOS and Android pull-to-refresh styles`
> 
> 3. **gsy_nested_pull_load_widget.dart**
> `Used in trend_page.dart, etc., configured with sliver effect`


## Compilation and Running Process

1. Set up the Flutter development environment (current Flutter SDK version **3.50.3**, the repo pins this version via `.fvmrc`, [FVM](https://fvm.app/) is recommended: `fvm install 3.50.3 && fvm use 3.50.3`), see [Setting up the environment](https://flutterchina.club).

2. Clone the code, run `Packages get` to install third-party packages. (Due to certain reasons beyond control, you may need to set up a proxy in China: [Proxy environment variables](https://flutterchina.club/setup-windows/))

>### 3. Important: You need to create an `ignoreConfig.dart` file in the lib/common/config/ directory yourself, and then enter your registered Github client_id and client_secret.

     class NetConfig {
       static const CLIENT_ID = "xxxx";
     
       static const CLIENT_SECRET = "xxxxxxxxxxx";
     }


   [      Register Github APP link](https://github.com/settings/applications/new), of course, the prerequisite is that you already have a github account (～￣▽￣)～.
 
### 4. If using secure login (authorization login), then in the above Github App registration, the Authorization callback URL field must be filled with `gsygithubapp://authed`

<div>
<img src="http://img.cdn.guoshuyu.cn/register0.png" width="426px"/>
<img src="http://img.cdn.guoshuyu.cn/register1.jpg" width="426px"/>
</div>

### 5. Please note before running

>### 1. Local Flutter SDK version 3.50.3 (pinned in `.fvmrc`, use `fvm use` to switch); 2. Have you executed `flutter pub get`; 3. For network and other issues, refer to: [If login fails or requests fail](https://github.com/CarGuo/gsy_github_app_flutter/issues/643)


### Download

#### APK download link: [APK download link 1](https://github.com/CarGuo/gsy_github_app_flutter/releases)
#### APK download link: [APK download link 2](https://www.openapk.net/gsygithubappflutter/com.shuyu.gsygithub.gsygithubappflutter/)
![openapk](https://www.openapk.net/images/openapk-badge.png)

| Type          | QR Code                                      |
| ----------- | ---------------------------------------- |
| **APK QR Code**  | ![](./download.png) |
| **iOS download not available** | |



## Project Structure Diagram

![](./framework2.png)




### Common Issues

* If package synchronization fails, it's usually because the package proxy is not set. You can refer to: [Environment variable issues](https://github.com/CarGuo/GSYGithubAppFlutter/issues/13)

* [If cloning is too slow, you can try downloading from the Gitee address](https://gitee.com/CarGuo/GSYGithubAppFlutter)

### Pull to refresh and interaction feedback

**8.2.6** fixes broken edges around the Moon and Earth’s glow on some Huawei phones. The animation below was captured on a Huawei HBN-AL00.

Pull down on the Feed tab to travel through a field of stars toward Earth. Hold still to watch Earth and the Moon rotate. Coastlines slip into shadow, and craters narrow and disappear at the Moon’s edge. The rim brightens at the refresh threshold. Release to see light sweep across the horizon. Short pulls, crossing the threshold and automatic refreshes stay silent.

<a href="./docs/images/dynamic-earth.png"><img src="./docs/images/dynamic-earth.webp" width="420" alt="Huawei phone capture of the rotating Earth, a moving rim of light, the Moon and twinkling stars"/></a>

On your first visit to the home screen, choose whether to enable **Sound and motion**. The app stays silent until you opt in. You can change this setting in the sidebar, just below the independent **Vibration** switch. Turning sound on plays the [refresh sound](./static/audio/refresh.wav?raw=true) once. Reopening the app stays silent.

<img src="./docs/images/pulse-en.png" width="320" alt="Separate Vibration and Sound and motion switches in the home sidebar"/>

#### Four new feedback cues in 8.2.5

Select a preview to hear the sound. Each animation shows the control in motion above the waveform of its sound.

| [New activity](./static/audio/newActivity.wav?raw=true) | [All read](./static/audio/allRead.wav?raw=true) | [Image saved](./static/audio/download.wav?raw=true) | [Action failed](./static/audio/failure.wav?raw=true) |
| :---: | :---: | :---: | :---: |
| <a href="./static/audio/newActivity.wav?raw=true"><img src="./docs/images/pulse-new-activity.webp" width="158" alt="The first card lifts and sparkles"/></a> | <a href="./static/audio/allRead.wav?raw=true"><img src="./docs/images/pulse-all-read.webp" width="158" alt="The icon dips and a check mark appears"/></a> | <a href="./static/audio/download.wav?raw=true"><img src="./docs/images/pulse-download.webp" width="158" alt="The download icon bounces and a check mark appears"/></a> | <a href="./static/audio/failure.wav?raw=true"><img src="./docs/images/pulse-failure.webp" width="158" alt="The control shakes gently"/></a> |

- **Manual refresh** plays at most one sound when the result arrives. The rim lights up with the sound before the globe retracts. New activity lifts the first card and adds a sparkle and a soft chime. An unchanged feed gets a low pulse. Leave the tab during a refresh and the result stays silent, even when you return.
- **Mark all as read** plays a confirmation only after unread notifications have been marked as read. Marking a single item stays silent.
- **Save an image** by tapping Download in the preview and choosing a location in the system dialog. Once the file is saved, the icon bounces with a soft droplet sound. Canceling stays silent. The limit is 20 MiB per image.
- **Failed actions** gently shake the control when refreshing, starring or unstarring, posting, replying, updating notifications or saving an image fails. Repeated failures play at most one sound per second.

Starring, posting and replying still play a soft confirmation on success. Tabs, filters and activity groups animate silently. Long release notes scroll while the title and buttons stay visible.

Use [Rive CLI](./docs/03-runbooks/flare-rive-migration.md#重建下拉地球) to rebuild the sky and globe texture and [Pulse Kit](./tool/pulse/README.md) to edit, audition and test all 29 interactions. Seven include sound. Normal builds use the exported assets.

### Details on foldables

On a medium-width inner screen, navigation moves to the bottom when both sides of the vertical fold have room for a list. Tap a repository on the left to see its details on the right. To read a long comment or review code across the whole screen, turn on **Force full-screen detail** in the home sidebar. The open repository moves with you. The cover screen uses one pane. Screens at least 840 dp wide keep the navigation rail.

| List and details side by side | Force full-screen detail on the same screen |
| :---: | :---: |
| <img src="./docs/images/fold-split-en.png" width="360" alt="Trending on the left and the GSY repository on the right, with navigation at the bottom"/> | <img src="./docs/images/fold-forced-en.png" width="360" alt="The same repository fills the inner screen"/> |

### User trends

On the Trending tab, tap the user icon in the lower right, then tap the country name in the upper right. Choose from 12 countries. The app remembers your choice. Select **App language** to follow the interface locale again.

Results include people and organizations, sorted by followers. The search uses the location on each GitHub profile, so an account listing only a city may be missing. Results load in groups of 20. A single progress indicator appears on first load and when switching countries.

<img src="./docs/images/trends-en.png" width="230" alt="Trending users on the cover screen with United States selected in the top right"/>

### Example Images

![](./ios.gif)

![](./theme.gif)

<img src="http://img.cdn.guoshuyu.cn/showapp1.jpg" width="426px"/>

<img src="http://img.cdn.guoshuyu.cn/showapp2.jpg" width="426px"/>

<img src="http://img.cdn.guoshuyu.cn/showapp3.jpg" width="426px"/>


### Framework

>Current Flutter SDK version 3.50.3

```
User Interaction → UI Layer(Widget/Page) → State Layer(Redux/Provider/Riverpod) → Service Layer(Repositories) 
       → Network Layer(Net) → GitHub API → Data Model(Model) → Local Storage(DB) → UI Update
```

```
┌─────────────────────────────────────────────────────────────────┐
│                         GSY GitHub App                          │
├─────────────┬───────────────┬────────────────┬─────────────────┤
│   UI Layer  │  State Layer  │  Service Layer │     Data Layer  │
├─────────────┼───────────────┼────────────────┼─────────────────┤
│             │               │                │                 │
│  ┌─────────┐│  ┌─────────┐  │  ┌─────────┐   │   ┌─────────┐   │
│  │ Pages   ││  │ Redux   │  │  │Repositories│  │   │ Models │   │
│  └─────────┘│  └─────────┘  │  └─────────┘   │   └─────────┘   │
│             │               │                │                 │
│  ┌─────────┐│  ┌─────────┐  │  ┌─────────┐   │   ┌─────────┐   │
│  │ Widgets ││  │ Provider│  │  │Network API│  │   │Database │   │
│  └─────────┘│  └─────────┘  │  └─────────┘   │   └─────────┘   │
│             │               │                │                 │
│  ┌─────────┐│  ┌─────────┐  │                │                 │
│  │Common UI││  │Riverpod │  │                │                 │
│  └─────────┘│  └─────────┘  │                │                 │
│             │               │                │                 │
│             │  ┌─────────┐  │                │                 │
│             │  │ Signals │  │                │                 │
│             │  └─────────┘  │                │                 │
│             │               │                │                 │
└─────────────┴───────────────┴────────────────┴─────────────────┘
```

```
lib/
├── main.dart              # Application entry point
├── main_prod.dart         # Production environment entry point
├── app.dart               # Application configuration and routing
├── common/                # Common functionality modules
│   ├── config/            # Application configuration
│   ├── event/             # Event bus
│   ├── local/             # Localization
│   ├── localization/      # Multi-language support
│   ├── net/               # Network requests
│   ├── repositories/      # Data repositories
│   ├── router/            # Routing configuration
│   ├── style/             # Style configuration
│   └── utils/             # Utility classes
├── db/                    # Database related
│   ├── provider/          # Database providers
│   ├── sql_manager.dart   # SQL manager
│   └── sql_provider.dart  # SQL provider
├── env/                   # Environment configuration
├── model/                 # Data models
├── page/                  # Pages
│   ├── debug/             # Debug pages
│   ├── dynamic/           # Dynamic pages
│   ├── home/              # Home page
│   ├── issue/             # Issue related pages
│   ├── login/             # Login page
│   ├── push/              # Push related pages
│   ├── release/           # Release related pages
│   ├── repos/             # Repository related pages
│   ├── search/            # Search page
│   ├── trend/             # Trend page
│   └── user/              # User related pages
├── provider/              # Provider state management
├── redux/                 # Redux state management
│   ├── middleware/        # Redux middleware
│   ├── gsy_state.dart     # Redux state definition
│   ├── login_redux.dart   # Login state management
│   └── user_redux.dart    # User state management
├── test/                  # Test related
└── widget/                # Custom widgets
    ├── anima/             # Animation widgets
    ├── markdown/          # Markdown rendering widgets
    ├── menu/              # Menu widgets
    ├── particle/          # Particle effect widgets
    ├── pull/              # Pull-to-refresh widgets
    └── state/             # State related widgets
```

Riverpod page state management:

```
┌───────────────────────────────────────────────────────────────────────────┐
│                         Page Architecture Overview                         │
└───────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ▼
┌───────────────────────────────────────────────────────────────────────────┐
│                              Global State                                  │
│  ┌───────────────────┐   ┌────────────────────┐   ┌────────────────────┐  │
│  │ appThemeProvider  │   │ appLocalProvider   │   │ appGrepProvider    │  │
│  │ (Theme Data)      │   │ (Localization)     │   │ (Grayscale Mode)   │  │
│  └───────────────────┘   └────────────────────┘   └────────────────────┘  │
└───────────────────────────────────────────────────────────────────────────┘
                                      │
                     ┌────────────────┴────────────────┐
                     ▼                                 ▼
┌─────────────────────────────────┐  ┌─────────────────────────────────────┐
│     TrendPage (Riverpod)        │  │       NotifyPage (Signals)          │
├─────────────────────────────────┤  ├─────────────────────────────────────┤
│                                 │  │                                     │
│┌─────────────────────────────┐  │  │┌───────────────────────────────────┐│
││      Riverpod Providers     │  │  ││         Signals State             ││
││┌───────────────────────────┐│  │  ││┌─────────────────────────────────┐││
│││    trendFirstProvider     ││  │  │││   notifySignal (List)           │││
│││    trendSecondProvider    ││  │  │││   notifyIndexSignal (int)       │││
││└───────────────────────────┘│  │  │││   signalPage (int)              │││
│└─────────────────────────────┘  │  ││└─────────────────────────────────┘││
│                                 │  │└───────────────────────────────────┘│
│┌─────────────────────────────┐  │  │┌───────────────────────────────────┐│
││  Local State (StatefulWidget)│  │  ││     SignalsMixin Processing      ││
││  - UI Controls              │  │  ││  - createEffect() for reactions   ││
││  - Filter Parameters        │  │  ││  - Manages data loading           ││
│└─────────────────────────────┘  │  ││  - Updates UI based on signals    ││
│                                 │  │└───────────────────────────────────┘│
└─────────────────────────────────┘  └─────────────────────────────────────┘
                     │                                 │
                     └────────────────┬────────────────┘
                                      ▼
┌───────────────────────────────────────────────────────────────────────────┐
│                            Data Layer                                      │
│  ┌───────────────────────────────────────────────────────────────────────┐ │
│  │                  ReposRepository / UserRepository                     │ │
│  │  ┌────────────────────────┐       ┌─────────────────────────────────┐ │ │
│  │  │ Network Request        │───┬──▶│ Database Providers              │ │ │
│  │  │ - API calls            │   │   │ - Data caching                  │ │ │
│  │  └────────────────────────┘   │   └─────────────────────────────────┘ │ │
│  │                               │                                       │ │
│  │                               │   ┌─────────────────────────────────┐ │ │
│  │                               └──▶│ Data Models                     │ │ │
│  │                                   │ - Structure definitions         │ │ │
│  │                                   └─────────────────────────────────┘ │ │
│  └───────────────────────────────────────────────────────────────────────┘ │
└───────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ▼
┌───────────────────────────────────────────────────────────────────────────┐
│                              UI Components                                 │
│  ┌────────────────────┐  ┌────────────────────┐  ┌────────────────────┐   │
│  │ View Models        │  │ List Items         │  │ Interactive UI     │   │
│  │ - Data Formatting  │  │ - Item Rendering   │  │ - User Actions     │   │
│  └────────────────────┘  └────────────────────┘  └────────────────────┘   │
└───────────────────────────────────────────────────────────────────────────┘
```

Provider page state management:

```
+-----------------------------------------------------+
|                   App User Interface                 |
+-----------------------------------------------------+
                          |
                          v
+-----------------------------------------------------+
|              RepositoryDetailPage (StatefulWidget)  |
|            with SingleTickerProviderStateMixin      |
+-----------------------------------------------------+
                          |
                          v
+-----------------------------------------------------+
|                   MultiProvider                      |
+-----------------------------------------------------+
        |                                 |
        v                                 v
+------------------+           +-----------------------+
| ReposNetWork     |<----------|  ReposDetailProvider  |
| Provider         |           |                       |
+---------+--------+           +-----------------------+
          |                                |
          |                                |
          v                                v
+-----------------------------------------------------+
|              Repository Data Services               |
| (ReposRepository, IssueRepository)                  |
+-----------------------------------------------------+
          |
          v
+-----------------------------------------------------+
|                Four Tab Pages (Consumers)           |
+-----------------------------------------------------+
    |           |           |           |
    v           v           v           v
+----------+ +----------+ +----------+ +----------+
| Info     | | Readme   | | Issues   | | Files    |
| Page     | | Page     | | Page     | | Page     |
+----------+ +----------+ +----------+ +----------+
    |           |           |           |
    |           |           |           |
    v           v           v           v
+-----------------------------------------------------+
|                GlobalKeys for Tab Access             |
| (infoListKey, readmeKey, issueListKey, fileListKey) |
+-----------------------------------------------------+

```
![](p1.png)
![](p2.png)
![](p3.png)
![](p4.png)


## Star History Chart

[![Star History Chart](https://api.star-history.com/svg?repos=CarGuo/gsy_github_app_flutter&type=Date)](https://star-history.com/#CarGuo/gsy_github_app_flutter&Date)




### LICENSE
```
CarGuo/GSYGithubAppFlutter is licensed under the
Apache License 2.0

A permissive license whose main conditions require preservation of copyright and license notices. 
Contributors provide an express grant of patent rights. 
Licensed works, modifications, and larger works may be distributed under different terms and without source code.
```



​
