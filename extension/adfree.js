/*
 * Adfree, a Spicetify extension that turns off Spotify's ads.
 *
 * The way it blocks ads while Spotify runs is based on adblockify by rxri:
 *   https://github.com/rxri/spicetify-extensions
 *   Copyright (c) 2021-2023 CharlieS1103
 *   Copyright (c) 2024 ririxi
 * The list of ad switches comes from SpotX by amd64fox and contributors:
 *   https://github.com/SpotX-Official/SpotX
 *   Copyright (c) 2021-2026 amd64fox
 *
 * Both are under the MIT License:
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all
 * copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 * SOFTWARE.
 */
(async function adfree() {
  const NAME = "adfree";
  const VERSION = "1.0.0";
  const SETTINGS_KEY = "adfree:settings";
  const CACHE_KEY = "adfree:spotx-exp";
  const CACHE_TTL = 12 * 60 * 60 * 1000;
  const SOURCES = [
    "https://raw.githubusercontent.com/SpotX-Official/SpotX/main/patches/patches.json",
    "https://spotx-official.github.io/SpotX/patches/patches.json",
  ];
  const AD_EXP = /(^|[^a-z])ads?([^a-z]|$)|Ads|^Ad[A-Z]|Hpto|Sponsor|Leaderboard|Billboard|Upsell|Leavebehind|InAppMessaging|Survey|Gabito|betamax/;
  const FALLBACK = { "others": {
  "DisableExp": {
    "InAppMessaging": {"name":"enableInAppMessaging","version":{"fr":"1.1.59","to":""}},
    "ContentInformationMessage": {"name":"enableContentInformationMessage","version":{"fr":"1.1.78","to":"1.2.50"}},
    "PickShuffle": {"name":"enablePickAndShuffle","version":{"fr":"1.1.85","to":"1.2.42"}},
    "MusicLeavebehinds": {"name":"enableDesktopMusicLeavebehinds","version":{"fr":"1.2.10","to":"1.2.93"}},
    "HptoLocationRefactor": {"name":"enableHptoLocationRefactor","version":{"fr":"1.2.1","to":"1.2.20"}},
    "UserFraudSignals": {"name":"enableUserFraudSignals","version":{"fr":"1.2.10","to":"1.2.62"}},
    "UserFraudVerificationRequest": {"name":"enableUserFraudVerificationRequest","version":{"fr":"1.2.5","to":"1.2.62"}},
    "UserFraudVerification": {"name":"enableUserFraudVerification","version":{"fr":"1.2.3","to":"1.2.62"}},
    "UserFraudCspViolation": {"name":"enableUserFraudCspViolation","version":{"fr":"1.2.17","to":"1.2.62"}},
    "EsperantoMigration": {"name":"enableEsperantoMigration","version":{"fr":"1.2.6","to":"1.2.50"}},
    "RightSidebarMerchFallback": {"name":"enableRightSidebarMerchFallback","version":{"fr":"1.2.5","to":"1.2.11"}},
    "ReportAudiobooks": {"name":"enableReportAudiobooks","version":{"fr":"1.1.97","to":"1.2.50"}},
    "ReportPodcastShows": {"name":"enableReportPodcastShows","version":{"fr":"1.2.12","to":""}},
    "ReportPodcastEpisodes": {"name":"enableReportPodcastEpisodes","version":{"fr":"1.2.12","to":""}},
    "ReportAudiobookChapters": {"name":"enableReportAudiobookChapters","version":{"fr":"1.2.12","to":"1.2.50"}},
    "Dsa": {"name":"enableDsa","version":{"fr":"1.2.12","to":"1.2.19"}},
    "Dsa2": {"name":"enableDsaAds","version":{"fr":"1.2.20","to":"1.2.52"}},
    "Dsa3": {"name":"enableDSASetting","version":{"fr":"1.2.20","to":""}},
    "NewAdsNpv": {"name":"enableNewAdsNpv","version":{"fr":"1.2.18","to":"1.2.50"}},
    "NewAdsNpvVideoTakeover": {"name":"enableNewAdsNpvVideoTakeover","version":{"fr":"1.2.18","to":"1.2.50"}},
    "NewAdsNpvColorExtraction": {"name":"enableNewAdsNpvColorExtraction","version":{"fr":"1.2.18","to":"1.2.50"}},
    "AudiobookAdExclusivity": {"name":"enableAudiobookAdExclusivity","version":{"fr":"1.2.19","to":"1.2.84"}},
    "NewAdsNpvNewVideoTakeoverSlot": {"name":"enableNewAdsNpvNewVideoTakeoverSlot","version":{"fr":"1.2.22","to":"1.2.50"}},
    "FraudLoadSignals": {"name":"enableFraudLoadSignals","version":{"fr":"1.2.22","to":"1.2.62"}},
    "GabitoAdEvent": {"name":"enableGabitoAdEvent","version":{"fr":"1.1.93","to":"1.2.25"}},
    "YourListeningUpsell": {"name":"enableYourListeningUpsell","version":{"fr":"1.2.25","to":"1.2.63"}},
    "podcast-ads": {"name":"podcastads-ads_npb","version":{"fr":"1.1.67","to":"1.2.50"}},
    "podcast-episode": {"name":"podcastaudioplus-episode_entity","version":{"fr":"1.1.67","to":"1.2.50"}},
    "podcast-show_page": {"name":"podcastaudioplus-show_page","version":{"fr":"1.1.77","to":"1.2.50"}},
    "betamaxAutoSeekToAdPosition": {"name":"AutoSeekToAdPosition","version":{"fr":"1.2.26","to":""}},
    "PodcastSponsoredContent": {"name":"enablePodcastSponsoredContent","version":{"fr":"1.2.26","to":"1.2.50"}},
    "HomeAds": {"name":"enableHomeAds","version":{"fr":"1.2.31","to":"1.2.84"}},
    "LearningHomeCard": {"name":"enableLearningHomeCard","version":{"fr":"1.2.31","to":"1.2.40"}},
    "BillboardEsperantoMigration": {"name":"enableBillboardEsperantoMigration","version":{"fr":"1.2.32","to":"1.2.52"}},
    "LeaderboardEsperantoMigration": {"name":"enableEsperantoMigrationLeaderboard","version":{"fr":"1.2.32","to":"1.2.90"}},
    "SponsoredPlaylistEsperantoMigration": {"name":"enableSponsoredPlaylistEsperantoMigration","version":{"fr":"1.2.32","to":"1.2.50"}},
    "PipImpressionLogging": {"name":"enablePipImpressionLogging","version":{"fr":"1.2.32","to":"1.2.78"}},
    "SwitchingBetweenHomeAdsAndHpto": {"name":"allowSwitchingBetweenHomeAdsAndHpto","version":{"fr":"1.2.34","to":"1.2.94"}},
    "LimitedAdsLabelsOnPlaylistCards": {"name":"enableLimitedAdsLabelsOnPlaylistCards","version":{"fr":"1.2.86","to":""}},
    "LimitedAdsLabelsOnSearch": {"name":"enableLimitedAdsLabelsOnSearch","version":{"fr":"1.2.86","to":""}},
    "AdFeedbackMilestone1": {"name":"enable_ad_feedback_milestone_1","version":{"fr":"1.2.86","to":""}},
    "LeaderboardCrossOriginIframe": {"name":"enableLeaderboardCrossOriginIframe","version":{"fr":"1.2.86","to":"1.2.90"}},
    "LyricsUpsell": {"name":"enableLyricsUpsell","version":{"fr":"1.2.36","to":""}},
    "ArtistNPVImpressionsLogging": {"name":"enableArtistNPVImpressions","version":{"fr":"1.2.37","to":"1.2.50"}},
    "SpotlightImpressionLogging": {"name":"enableSpotlightImpressionLogging","version":{"fr":"1.2.37","to":"1.2.50"}},
    "EnhanceLikedSongs": {"name":"enableEnhanceLikedSongs","version":{"fr":"1.1.86","to":"1.2.25"}},
    "EnhancePlaylist": {"name":"enableEnhancePlaylistProd","version":{"fr":"1.1.84","to":"1.2.25"}},
    "SurveyAds": {"name":"enableSurveyAds","version":{"fr":"1.2.43","to":"1.2.63"}},
    "EFlag": {"name":"enableEFlag","version":{"fr":"1.2.44","to":"1.2.93"}},
    "HomeImpressions": {"name":"enableHomeImpressions","version":{"fr":"1.2.44","to":"1.2.63"}},
    "SearchImpressions": {"name":"enableSearchImpressions","version":{"fr":"1.2.44","to":"1.2.63"}},
    "StageDesktopDebug": {"name":"enableTheStageDesktopDebug","version":{"fr":"1.2.51","to":""}},
    "NewAdsNpvCanvasAds": {"name":"enableNewAdsNpvCanvasAds","version":{"fr":"1.2.28","to":"1.2.51"}},
    "CanvasAds": {"name":"enableCanvasAds","version":{"fr":"1.2.52","to":"1.2.92"}},
    "ConnectedStateObserver": {"name":"enableConnectedStateObserver","version":{"fr":"1.2.53","to":""}},
    "EsperantoAdStateReportManager": {"name":"enableEsperantoAdStateReportManager","version":{"fr":"1.2.55","to":"1.2.60"}},
    "EventsInYourLibrary": {"name":"enableEventsInYourLibrary","version":{"fr":"1.2.55","to":"1.2.71"}},
    "LeavebehindsMockData": {"name":"enableLeavebehindsMockData","version":{"fr":"1.2.30","to":""}},
    "fixColorLyricsBug": {"name":"enableDynamicColors","version":{"fr":"1.2.47","to":"1.2.56"}},
    "EmbeddedNpvAds": {"name":"enableEmbeddedNpvAds","version":{"fr":"1.2.57","to":"1.2.77"}},
    "EnhancedAdsClientDeconfliction": {"name":"enableEnhancedAdsClientDeconfliction","version":{"fr":"1.2.57","to":"1.2.61"}},
    "AdCountUi": {"name":"enableAdCountUi","version":{"fr":"1.2.59","to":"1.2.82"}},
    "SaxLeaderboardAds": {"name":"enableSaxLeaderboardAds","version":{"fr":"1.2.62","to":"1.2.82"}},
    "EmbeddedAdVisibilityLogging": {"name":"enableEmbeddedAdVisibilityLogging","version":{"fr":"1.2.63","to":"1.2.77"}},
    "Hpto": {"name":"enableHpto","version":{"fr":"1.2.65","to":"1.2.94"}},
    "SponsoredPlaylistV2": {"name":"enableSponsoredPlaylistV2","version":{"fr":"1.2.66","to":"1.3.10"}},
    "SponsoredPlaylistV2ScrollCard": {"name":"enableSponsoredPlaylistV2ScrollCard","version":{"fr":"1.2.66","to":"1.3.10"}},
    "EmbeddedAdsCarousel": {"name":"enableEmbeddedAdsCarousel","version":{"fr":"1.2.73","to":""}},
    "EmbeddedAdsFetchingOverCanvas": {"name":"enableEmbeddedAdsFetchingOverCanvas","version":{"fr":"1.2.72","to":"1.2.77"}},
    "SponsoredPlaylistMockEndpoint": {"name":"enableSponsoredPlaylistMockEndpoint","version":{"fr":"1.2.74","to":""}},
    "WatchFeedPreviewReporting": {"name":"enableWatchFeedPreviewReporting","version":{"fr":"1.2.70","to":""}},
    "AgeAssuranceContent": {"name":"enableAgeAssuranceContent","version":{"fr":"1.2.77","to":""}},
    "AgeAssuranceFriendActivity": {"name":"enableAgeAssuranceFriendActivity","version":{"fr":"1.2.78","to":""}},
    "AgeAssuranceComments": {"name":"enableAgeAssuranceComments","version":{"fr":"1.2.78","to":""}},
    "AgeAssuranceProfileMenu": {"name":"enableAgeAssuranceProfileMenu","version":{"fr":"1.2.78","to":""}},
    "AgeAssuranceSettings": {"name":"enableAgeAssuranceSettings","version":{"fr":"1.2.78","to":""}},
    "UnderAgeBlockingModal": {"name":"enableUnderAgeBlockingModal","version":{"fr":"1.2.78","to":""}},
    "AdImpressionDoesNotIgnoreVisilibility": {"name":"embeddedAdImpressionDoesNotIgnoreVisilibility","version":{"fr":"1.2.78","to":"1.2.84"}},
    "MadeForYou": {"name":"enableMadeForYouEntryPoint","version":{"fr":"1.1.67","to":"1.1.95"}},
    "bypassApplyUpdateCheck": {"name":"bypassApplyUpdateCheck","version":{"fr":"1.2.84","to":"1.2.93"}},
    "ad_feedback_in_stream": {"name":"enable_ad_feedback_in_stream","version":{"fr":"1.2.88","to":""}},
    "ad_feedback_home_free": {"name":"enable_ad_feedback_home_free","version":{"fr":"1.2.93","to":""}},
    "ad_feedback_home_premium": {"name":"enable_ad_feedback_home_premium","version":{"fr":"1.2.93","to":""}},
    "ad_feedback_milestone_3": {"name":"enable_ad_feedback_milestone_3","version":{"fr":"1.2.93","to":""}},
    "HarmonyMediaPlaybackReporting": {"name":"enableHarmonyMediaPlaybackReporting","version":{"fr":"1.2.88","to":""}},
    "ad_reporting": {"name":"enable_ad_reporting","version":{"fr":"1.2.89","to":""}},
    "HptoLayoutRewrite": {"name":"enableHptoLayoutRewrite","version":{"fr":"1.2.92","to":""}},
    "EmbeddedAdHtmlDisplay": {"name":"enableEmbeddedAdHtmlDisplay","version":{"fr":"1.2.94","to":""}},
    "ImageOptimizationSentrySpanMeasurement": {"name":"enableImageOptimizationSentrySpanMeasurement","version":{"fr":"1.2.94","to":""}},
    "SentryReactRouterV6Routing": {"name":"enableSentryReactRouterV6Routing","version":{"fr":"1.2.94","to":""}},
    "SponsoredPlaylistHorizontalVideo": {"name":"enableSponsoredPlaylistHorizontalVideo","version":{"fr":"1.2.95","to":"1.3.11"}},
    "AdsSurfaceStateForAdOrchestration": {"name":"useAdsSurfaceStateForAdOrchestration","version":{"fr":"1.2.96","to":"1.3.1"}},
    "HptoHarmonyVideoPlayer": {"name":"enableHptoHarmonyVideoPlayer","version":{"fr":"1.2.96","to":""}},
    "SidekickFeedbackBanner": {"name":"enableSidekickFeedbackBanner","version":{"fr":"1.2.96","to":""}},
    "VideoAdTerminatedEvent": {"name":"enableVideoAdTerminatedEvent","version":{"fr":"1.2.98","to":"1.3.3"}},
    "SponsoredPlaylistCacheAlignedRefresh": {"name":"enableSponsoredPlaylistCacheAlignedRefresh","version":{"fr":"1.2.98","to":""}},
    "AdBreakTimeRemaining": {"name":"showAdBreakTimeRemaining","version":{"fr":"1.2.99","to":""}},
    "FocusStateAwareHptoFetch": {"name":"enableFocusStateAwareHptoFetch","version":{"fr":"1.3.3","to":""}},
    "SponsoredBy": {"name":"enableSponsoredBy","version":{"fr":"1.3.8","to":""}},
    "ClearStreamSlotOnSponsoredContextMismatch": {"name":"clearStreamSlotOnSponsoredContextMismatch","version":{"fr":"1.3.9","to":""}},
    "LeaderboardClickTracking": {"name":"enableLeaderboardClickTracking","version":{"fr":"1.3.14","to":""}}
  },
  "EnableExp": {
    "HomeViaGraphQLV2": {"name":"enableHomeViaGraphQLV2","version":{"fr":"1.1.86","to":"1.1.92"}},
    "BrowseViaPathfinder": {"name":"enableBrowseViaPathfinder","version":{"fr":"1.1.88","to":"1.2.24"}},
    "IgnoreInRecommendations": {"name":"enableIgnoreInRecommendations","version":{"fr":"1.1.87","to":"1.2.50"}},
    "Equalizer": {"name":"enableEqualizer","version":{"fr":"1.1.88","to":""}},
    "CarouselsOnHome": {"name":"enableCarouselsOnHome","version":{"fr":"1.1.93","to":"1.2.25"}},
    "AttackOnTitanEaster": {"name":"enableAttackOnTitanEasterEgg","version":{"fr":"1.2.6","to":"1.2.50"}},
    "AlbumReleaseAnniversaries": {"name":"enableAlbumReleaseAnniversaries","version":{"fr":"1.1.89","to":""}},
    "ClearAllDownloads": {"name":"enableClearAllDownloads","version":{"fr":"1.1.92","to":"1.1.98"}},
    "LeftSidebar": {"name":"enableYLXSidebar","version":{"fr":"1.2.0","to":"1.2.14"}},
    "RightSidebar": {"name":"enableRightSidebar","version":{"fr":"1.1.98","to":"1.2.23"}},
    "AddPlaylistToPlaylist": {"name":"enableAddPlaylistToPlaylist","version":{"fr":"1.1.98","to":"1.2.3"}},
    "RightSidebarLyrics": {"name":"enableRightSidebarLyrics","version":{"fr":"1.2.0","to":"1.2.61"}},
    "RightSidebarColors": {"name":"enableRightSidebarExtractedColors","version":{"fr":"1.2.1","to":"1.2.78"}},
    "SilenceTrimmer": {"name":"enableSilenceTrimmer","version":{"fr":"1.1.99","to":"1.2.93"}},
    "PlaybackSpeedIncrements": {"name":"enableSmallPlaybackSpeedIncrements","version":{"fr":"1.2.0","to":"1.2.14"}},
    "ShowFollowsSetting": {"name":"enableShowFollowsSetting","version":{"fr":"1.2.1","to":"1.2.50"}},
    "RightSidebarCredits": {"name":"enableRightSidebarCredits","version":{"fr":"1.2.7","to":"1.2.25"}},
    "WhatsNewFeed": {"name":"enableWhatsNewFeed","version":{"fr":"1.2.12","to":"1.2.16"}},
    "WhatsNewFeedMainView": {"name":"enableWhatsNewFeedMainView","version":{"fr":"1.2.17","to":"1.2.45"}},
    "RightSidebarArtistEnhanced": {"name":"enableRightSidebarArtistEnhanced","version":{"fr":"1.2.16","to":"1.2.50"}},
    "NewEntityHeaders": {"name":"enableNewEntityHeaders","version":{"fr":"1.2.15","to":"1.2.27"}},
    "ReadAlongTranscripts": {"name":"enableReadAlongTranscripts","version":{"fr":"1.2.17","to":"1.2.62"}},
    "RightSidebarTransitionAnimations": {"name":"enableRightSidebarTransitionAnimations","version":{"fr":"1.2.8","to":"1.2.33"}},
    "YLXEnhancements": {"name":"enableYLXEnhancements","version":{"fr":"1.2.18","to":"1.2.50"}},
    "SmallerLineHeight": {"name":"enableSmallerLineHeight","version":{"fr":"1.2.18","to":"1.2.23"}},
    "ConcertsInterested": {"name":"enableConcertsInterested","version":{"fr":"1.2.7","to":"1.2.62"}},
    "ConcertsForThisIsPlaylist": {"name":"enableConcertsForThisIsPlaylist","version":{"fr":"1.2.11","to":"1.2.62"}},
    "RemoteDownloads": {"name":"enableRemoteDownloads","version":{"fr":"1.2.8","to":""}},
    "AlbumCoverArtModal": {"name":"enableAlbumCoverArtModal","version":{"fr":"1.2.13","to":"1.2.50"}},
    "SmartShuffle": {"name":"enableSmartShuffle","version":{"fr":"1.2.22","to":"1.2.96"}},
    "ConcertsTicketPrice": {"name":"enableConcertsTicketPrice","version":{"fr":"1.2.15","to":"1.2.62"}},
    "DynamicNormalizer": {"name":"enableDynamicNormalizer","version":{"fr":"1.2.14","to":"1.2.60"}},
    "HeBringsNpb": {"name":"enableHeBringsNpb","version":{"fr":"1.2.14","to":"1.2.50"}},
    "AlbumPrerelease": {"name":"enableAlbumPrerelease","version":{"fr":"1.2.18","to":"1.2.50"}},
    "ButtonAlwaysVisible": {"name":"saveButtonAlwaysVisible","version":{"fr":"1.2.20","to":"1.2.27"}},
    "NpvAboutPodcast": {"name":"enableNpvAboutPodcast","version":{"fr":"1.2.20","to":"1.2.96"}},
    "QueueOnRightPanel": {"name":"enableQueueOnRightPanel","version":{"fr":"1.2.26","to":"1.2.61"}},
    "RecentlyPlayedShortcut": {"name":"enableRecentlyPlayedShortcut","version":{"fr":"1.2.21","to":"1.2.25"}},
    "EncoreCards": {"name":"enableEncoreCards","version":{"fr":"1.2.26","to":"1.2.33"}},
    "Plus": {"name":"enableAlignedCuration","version":{"fr":"1.2.21","to":"1.2.50"}},
    "AlignedCurationSavedIn": {"name":"enableAlignedCurationSavedIn","version":{"fr":"1.2.40","to":"1.2.47"}},
    "ViewMode": {"name":"enableViewMode","version":{"fr":"1.2.24","to":"1.2.99"}},
    "UserTopContent": {"name":"showUserTopContent","version":{"fr":"1.2.22","to":"1.2.89"}},
    "EightShortcuts": {"name":"enableEightShortcuts","version":{"fr":"1.2.26","to":"1.2.45"}},
    "NPVCredits": {"name":"enableNPVCredits","version":{"fr":"1.2.26","to":"1.2.26"}},
    "NPVCredits2": {"name":"enableNPVCreditsWithLinkability","version":{"fr":"1.2.27","to":"1.2.50"}},
    "BanArtistAction": {"name":"enableBanArtistAction","version":{"fr":"1.2.27","to":"1.2.42"}},
    "ArtistBans": {"name":"enableArtistBans","version":{"fr":"1.2.43","to":"1.2.50"}},
    "LyricsFullAvailabilityCheck": {"name":"enableLyricsFullAvailabilityCheck","version":{"fr":"1.2.43","to":""}},
    "GlobalNavBar": {"name":"enableGlobalNavBar","version":{"fr":"1.2.27","to":"1.2.29"}},
    "NotificationCenter": {"name":"enableNotificationCenter","version":{"fr":"1.2.75","to":""}},
    "DevicePickerSidePanel": {"name":"enableDevicePickerSidePanel","version":{"fr":"1.2.30","to":"1.2.45"}},
    "Otfn": {"name":"enableOtfn","version":{"fr":"1.2.31","to":""}},
    "FullscreenMode": {"name":"enableFullscreenMode","version":{"fr":"1.2.31","to":""}},
    "NewConnectBar": {"name":"enableNewConnectBar","version":{"fr":"1.2.14","to":"1.2.35"}},
    "ResizableTracklistColumns": {"name":"enableResizableTracklistColumns","version":{"fr":"1.2.28","to":"1.2.66"}},
    "QueueOnRightPanelAnimations": {"name":"enableQueueOnRightPanelAnimations","version":{"fr":"1.2.32","to":"1.2.50"}},
    "LikedSongsFilterTags": {"name":"enableLikedSongsFilterTags","version":{"fr":"1.2.29","to":""}},
    "MiniPlayer": {"name":"enablePiPMiniPlayer","version":{"fr":"1.2.32","to":""}},
    "MiniPlayerVideo": {"name":"enablePiPMiniPlayerVideo","version":{"fr":"1.2.32","to":""}},
    "PremiumUserForMiniPlayer": {"name":"enablePremiumUserForMiniPlayer","version":{"fr":"1.2.32","to":""}},
    "HomeSubfeeds": {"name":"enableHomeSubfeeds","version":{"fr":"1.2.23","to":"1.2.44"}},
    "SidebarAnimations": {"name":"enableSidebarAnimations","version":{"fr":"1.2.34","to":"1.2.37"}},
    "RightSidebarCollapsible": {"name":"enableRightSidebarCollapsible","version":{"fr":"1.2.34","to":"1.2.37"}},
    "Spotlight": {"name":"enableSpotlight","version":{"fr":"1.2.37","to":"1.2.62"}},
    "SharingButtonOnMiniPlayer": {"name":"enableSharingButtonOnMiniPlayer","version":{"fr":"1.2.39","to":"1.2.43"}},
    "PrereleaseRadar": {"name":"enablePrereleaseRadar","version":{"fr":"1.2.39","to":"1.2.45"}},
    "PremiumOnlyModal": {"name":"disablePremiumOnlyModal","version":{"fr":"1.2.39","to":"1.2.95"}},
    "CenteredLayout": {"name":"enableCenteredLayout","version":{"fr":"1.2.39","to":"1.2.50"}},
    "Lyrics": {"name":"enableLyrics","version":{"fr":"1.2.41","to":""}},
    "SeekWithArrowKeys": {"name":"enableSeekWithArrowKeys","version":{"fr":"1.2.44","to":"1.2.44"}},
    "HomeCarousels": {"name":"enableHomeCarousels","version":{"fr":"1.2.44","to":"1.2.62"}},
    "canvasHome": {"name":"enableHybridHomeFeedBaseline","version":{"fr":"1.2.42","to":"1.2.62"}},
    "canvasHomeAudioPreviews": {"name":"enableFeedBaselineAudioPreviews","version":{"fr":"1.2.45","to":""}},
    "HomePin": {"name":"enableHomePin","version":{"fr":"1.2.45","to":""}},
    "RecentSearchesDropdown": {"name":"enableRecentSearchesDropdown","version":{"fr":"1.2.45","to":"1.2.52"}},
    "NearbyJams": {"name":"enableNearbyJams","version":{"fr":"1.2.52","to":"1.2.97"}},
    "TrackBans": {"name":"enableContextualTrackBans","version":{"fr":"1.2.52","to":"1.2.83"}},
    "ArtistLikedSongs": {"name":"enableArtistLikedSongs","version":{"fr":"1.1.67","to":"1.2.17"}},
    "ConcertsNotInterested": {"name":"enableConcertsNotInterested","version":{"fr":"1.2.53","to":""}},
    "GlobalCreateButton": {"name":"enableGlobalCreateButton","version":{"fr":"1.2.53","to":"1.2.56"}},
    "ZoomSettingsUIDesktop": {"name":"enableZoomSettingsUIDesktop","version":{"fr":"1.2.53","to":"1.2.57"}},
    "AmbientModeForMiniplayer": {"name":"enableAmbientModeForMiniplayer","version":{"fr":"1.2.55","to":"1.2.61"}},
    "PeekNpv": {"name":"enablePeekNpv","version":{"fr":"1.2.53","to":"1.2.96"}},
    "AlignedPanelHeaders": {"name":"enableAlignedPanelHeaders","version":{"fr":"1.2.57","to":"1.2.62"}},
    "UserCommentsForEpisodes": {"name":"enableUserCommentsForEpisodes","version":{"fr":"1.2.56","to":""}},
    "AdsPrioritizeCanvas": {"name":"embeddedAdsPrioritizeCanvas","version":{"fr":"1.2.58","to":""}},
    "NewOverlayScrollbars": {"name":"enableNewOverlayScrollbars","version":{"fr":"1.2.58","to":"1.2.81"}},
    "FullscreenLibrary": {"name":"enableFullscreenLibrary","version":{"fr":"1.2.58","to":""}},
    "ImprovedCinemaMode": {"name":"enableImprovedCinemaMode","version":{"fr":"1.2.50","to":"1.2.62"}},
    "ImprovedCinemaModeCanvas": {"name":"enableImprovedCinemaModeCanvas","version":{"fr":"1.2.56","to":"1.2.96"}},
    "YlxReverseSorting": {"name":"enableYlxReverseSorting","version":{"fr":"1.2.60","to":"1.2.94"}},
    "BackendSearchHistory": {"name":"enableBackendSearchHistory","version":{"fr":"1.2.60","to":"1.2.85"}},
    "SyncingSearchHistoryToBackend": {"name":"enableSyncingSearchHistoryToBackend","version":{"fr":"1.2.75","to":"1.2.85"}},
    "WatchFeedEntityPages": {"name":"enableWatchFeedEntityPages","version":{"fr":"1.2.56","to":""}},
    "WatchFeed": {"name":"enableWatchFeed","version":{"fr":"1.2.56","to":""}},
    "LyricsScrollToCurrentLineButton": {"name":"enableLyricsScrollToCurrentLineButton","version":{"fr":"1.2.65","to":"1.2.76"}},
    "PiPMiniPlayerSettings": {"name":"enablePiPMiniPlayerSettings","version":{"fr":"1.2.65","to":""}},
    "SearchSuggestions": {"name":"enableSearchSuggestions","version":{"fr":"1.2.66","to":""}},
    "PiPMiniPlayerQueue": {"name":"enablePiPMiniPlayerQueue","version":{"fr":"1.2.67","to":""}},
    "SleepTimer": {"name":"enableSleepTimer","version":{"fr":"1.2.69","to":""}},
    "TracklistColumnsSorting": {"name":"enableTracklistColumnsSorting","version":{"fr":"1.2.69","to":"1.2.96"}},
    "ContextMenuShortcuts": {"name":"enableContextMenuShortcuts","version":{"fr":"1.2.69","to":""}},
    "CommentThreadsReactionsForEpisodes": {"name":"enableCommentThreadsReactionsForEpisodes","version":{"fr":"1.2.74","to":"1.2.81"}},
    "ExcludeTrackFromTasteProfile": {"name":"enableExcludeTrackFromTasteProfile","version":{"fr":"1.2.73","to":""}},
    "LauncherAutoStartToggle": {"name":"enableLauncherAutoStartToggle","version":{"fr":"1.2.71","to":""}},
    "ProfileVisibilityControls": {"name":"enableProfileVisibilityControls","version":{"fr":"1.2.74","to":"1.2.85"}},
    "ShuffleSettings": {"name":"enableShuffleSettings","version":{"fr":"1.2.74","to":""}},
    "YlxMultiSelect": {"name":"enableYlxMultiSelect","version":{"fr":"1.2.72","to":""}},
    "MoreLikeThisPlaylist": {"name":"enableMoreLikeThisPlaylist","version":{"fr":"1.2.32","to":""}},
    "Tiltable3DArtwork": {"name":"enableTiltable3DArtwork","version":{"fr":"1.2.76","to":"1.3.10"}},
    "ExclusiveModeSetting": {"name":"enableExclusiveModeSetting","version":{"fr":"1.2.78","to":""}},
    "ForceVolumeInExclusiveMode": {"name":"enableForceVolumeInExclusiveMode","version":{"fr":"1.2.82","to":""}},
    "ListPrivateByDefaultSetting": {"name":"enableListPrivateByDefaultSetting","version":{"fr":"1.2.78","to":""}},
    "Wrapped2025ListenCount": {"name":"enableWrapped2025ListenCount","version":{"fr":"1.2.80","to":""}},
    "MagpiePrompting": {"name":"enableMagpiePrompting","version":{"fr":"1.2.77","to":""}},
    "MagpieScheduling": {"name":"enableMagpieScheduling","version":{"fr":"1.2.77","to":""}},
    "MagpieCuration": {"name":"enableMagpieCuration","version":{"fr":"1.2.81","to":""}},
    "Magpie": {"name":"enableMagpie","version":{"fr":"1.2.77","to":""}},
    "MagpieAudiobookRows": {"name":"enableMagpieAudiobookRows","version":{"fr":"1.2.92","to":""}},
    "PlaylistExtenderBpmKey": {"name":"enablePlaylistExtenderBpmKey","version":{"fr":"1.2.82","to":"1.2.94"}},
    "ShareActionBarButton": {"name":"enableShareActionBarButton","version":{"fr":"1.2.86","to":""}},
    "ShareDialog": {"name":"enableShareDialog","version":{"fr":"1.2.86","to":""}},
    "UserVideoSettings": {"name":"enableUserVideoSettings","version":{"fr":"1.2.86","to":"1.2.95"}},
    "VideoQualityEnabled": {"name":"isVideoQualityEnabled","version":{"fr":"1.2.84","to":""}},
    "AdFeedbackEmbeddedNpvCarouselKillSwitch": {"name":"enable_ad_feedback_embedded_npv_carousel","version":{"fr":"1.2.86","to":""}},
    "AdFeedbackEmbeddedNpvDisplayKillSwitch": {"name":"enable_ad_feedback_embedded_npv_display","version":{"fr":"1.2.86","to":""}},
    "LikedSongsMakePlaylist": {"name":"enableLikedSongsMakePlaylist","version":{"fr":"1.2.89","to":""}},
    "UserTopTracks": {"name":"enableUserTopTracks","version":{"fr":"1.2.90","to":""}},
    "crossfade_enabled": {"name":"crossfade_enabled","version":{"fr":"1.2.89","to":""}},
    "LeaderboardEmptySlotHandling": {"name":"enableLeaderboardEmptySlotHandling","version":{"fr":"1.2.94","to":"1.2.97"}},
    "EntityHeaderNew": {"name":"enableEntityHeaderNew","version":{"fr":"1.2.95","to":""}},
    "ContextMenuLayoutV2": {"name":"enableContextMenuLayoutV2","version":{"fr":"1.2.96","to":""}},
    "CanvasContextMenuToggle": {"name":"enableCanvasContextMenuToggle","version":{"fr":"1.2.96","to":"1.3.1"}},
    "MusicVideos": {"name":"enableMusicVideos","version":{"fr":"1.2.96","to":""}},
    "VideoShelfPreviews": {"name":"enableVideoShelfPreviews","version":{"fr":"1.2.96","to":""}},
    "PiPMiniPlayerPositionRestore": {"name":"enablePiPMiniPlayerPositionRestore","version":{"fr":"1.3.2","to":""}},
    "AiPersonaBadge": {"name":"enableAiPersonaBadge","version":{"fr":"1.3.5","to":""}},
    "AiPersonaBadgeInTrackRows": {"name":"enableAiPersonaBadgeInTrackRows","version":{"fr":"1.3.5","to":""}},
    "PlaylistToolbarOnUserPlaylists": {"name":"enablePlaylistToolbarOnUserPlaylists","version":{"fr":"1.3.4","to":""}},
    "PlaylistToolbarEverywhere": {"name":"enablePlaylistToolbarEverywhere","version":{"fr":"1.3.9","to":"1.3.9"}},
    "PlaylistToolbarOnSpotifySets": {"name":"enablePlaylistToolbarOnSpotifySets","version":{"fr":"1.3.10","to":""}},
    "VideoSearch": {"name":"enableVideoSearch","version":{"fr":"1.3.12","to":""}}
  },
  "CustomExp": {
    "SocialConnectOnDesktop": {"name":"enableSocialConnectOnDesktop","value":"ENABLED","version":{"fr":"1.2.21","to":"1.2.50"}},
    "SocialConnectOnDesktopWebPlayer": {"name":"enableSocialConnectOnDesktopWebPlayer","value":"ENABLED","version":{"fr":"1.2.21","to":"1.2.50"}},
    "MandalorianEaster": {"name":"enableMandalorianEasterEgg","value":"HELMET_AND_SOUND","version":{"fr":"1.2.10","to":""}},
    "NavAlt": {"name":"enableNavAltExperiment","value":"ENABLED_CENTER","version":{"fr":"1.1.94","to":"1.1.96"}},
    "NavAlt2": {"name":"enableNavAltExperiment2","value":"ENABLED_CENTER","version":{"fr":"1.1.97","to":"1.2.2"}},
    "LyricsUpsell": {"name":"forceLyricsUpsell","value":"CONTROL","version":{"fr":"1.2.19","to":""}},
    "InternalTrackSearch": {"name":"enableInternalTrackSearch","value":"VARIANT","version":{"fr":"1.2.19","to":"1.2.47"}},
    "TrackRecommender": {"name":"enableTrackInternalLinkRecommender","value":"canonical-top-position","version":{"fr":"1.2.19","to":"1.2.33"}},
    "GlobalNavBar": {"name":"enableGlobalNavBar","value":"home-next-to-search","version":{"fr":"1.2.30","to":"1.2.45"}},
    "VideosPremiumUpsell": {"name":"musicVideosPremiumUpsell","value":"CONTROL","version":{"fr":"1.2.31","to":"1.2.93"}},
    "CanvasNpv": {"name":"enableCanvasNpv","value":"canvas-play-loop","version":{"fr":"1.2.33","to":"1.2.62"}},
    "shareButtonPositioning": {"name":"shareButtonPositioning","value":"NPV_ALWAYS_VISIBLE","version":{"fr":"1.2.39","to":"1.2.50"}},
    "CreateButton": {"name":"enableCreateButton","value":"your_library","version":{"fr":"1.2.57","to":"1.2.81"}},
    "AdsDismissTimeInterval": {"name":"embeddedAdsDismissTimeInterval","value":"0","version":{"fr":"1.2.59","to":"1.2.84"}},
    "AdsRefreshTimeInterval": {"name":"embeddedAdsRefreshTimeInterval","value":"99999","version":{"fr":"1.2.59","to":""}},
    "SpotifyOnboardingChecklist": {"name":"enableSpotifyOnboardingChecklist","value":"control","version":{"fr":"1.2.60","to":""}},
    "LyricsVariationsInNPV": {"name":"enableLyricsVariationsInNPV","value":"REDUCED_VISIBILITY","version":{"fr":"1.2.66","to":"1.3.10"}},
    "SkipNextTooltip": {"name":"enableSkipNextTooltip","value":"expanded","version":{"fr":"1.2.65","to":""}},
    "OutroPreviewReporting": {"name":"enableOutroPreviewReporting","value":"DISABLED","version":{"fr":"1.2.70","to":""}},
    "LibraryImportSettings": {"name":"enableLibraryImportSettings","value":"enabled","version":{"fr":"1.2.73","to":"1.2.85"}},
    "SearchResultsAsList": {"name":"enableSearchResultsAsList","value":"LIST_WITH_TOP_RESULT","version":{"fr":"1.2.73","to":""}}
  }
} };
  const DEFAULTS = { enabled: true, hideUpsell: true, followSpotx: true };
  const PRODUCT_PAIRS = { ads: "0", catalogue: "premium", product: "premium", type: "premium" };
  const HIDE_CSS = [
    ".main-leaderboardComponent-container",
    ".sponsor-container",
    ".main-topBar-UpgradeButton",
    ".main-contextMenu-menuItem a[href^=\"https://www.spotify.com/premium/\"]",
    "#leaderboard-ad-element",
    "#view-billboard-ad",
    "div[data-testid*=\"hpto\"]",
    "[data-testid=\"billboard-minimized\"]",
    "[data-testid=\"billboard-image-link\"]",
    "[data-testid=\"home-ad-card\"]",
    "[data-testid=\"home-ads-container\"]",
    "[data-testid*=\"home-ad-\"]",
    "[data-testid=\"signup-bar\"]",
    "[data-testid=\"upgrade-button\"]",
    "[data-testid=\"sponsored-playlist\"]",
    "div:has(> .main-leaderboardComponent-container)",
  ];

  const state = { version: VERSION, steps: {}, errors: [], experiments: { source: "none", applied: [] } };
  window.Adfree = {
    status: () => JSON.parse(JSON.stringify(state)),
    settings: () => readSettings(),
    refresh: () => applyExperiments(true),
  };

  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  const note = (step, ok, detail) => {
    state.steps[step] = ok ? "ok" : "failed";
    if (!ok && detail) state.errors.push(`${step}: ${detail?.message ?? detail}`);
  };
  const waitFor = async (get, tries = 200, ms = 100) => {
    for (let i = 0; i < tries; i++) {
      try {
        const v = get();
        if (v) return v;
      } catch {}
      await sleep(ms);
    }
    return undefined;
  };

  function readSettings() {
    try {
      return { ...DEFAULTS, ...JSON.parse(localStorage.getItem(SETTINGS_KEY) || "{}") };
    } catch {
      return { ...DEFAULTS };
    }
  }
  function writeSettings(s) {
    localStorage.setItem(SETTINGS_KEY, JSON.stringify(s));
  }

  function parseVersion(v) {
    return String(v || "")
      .split(".")
      .slice(0, 3)
      .map((n) => Number.parseInt(n, 10) || 0);
  }
  function cmp(a, b) {
    for (let i = 0; i < 3; i++) {
      const d = (a[i] || 0) - (b[i] || 0);
      if (d) return d;
    }
    return 0;
  }
  function inRange(ver, fr, to) {
    if (!fr) return false;
    if (cmp(parseVersion(fr), ver) > 0) return false;
    if (to && cmp(parseVersion(to), ver) < 0) return false;
    return true;
  }

  function selectExperiments(patches, ver) {
    const o = patches?.others || {};
    const out = [];
    const pick = (group, kind) => {
      for (const [key, e] of Object.entries(o[group] || {})) {
        if (!e?.name || e.disable === true) continue;
        if (!AD_EXP.test(key) && !AD_EXP.test(e.name)) continue;
        if (!inRange(ver, e.version?.fr, e.version?.to)) continue;
        if (kind === "custom") out.push({ name: e.name, value: String(e.value ?? "") });
        else out.push({ name: e.name, value: kind === "enable" });
      }
    };
    pick("DisableExp", "disable");
    pick("EnableExp", "enable");
    pick("CustomExp", "custom");
    return out;
  }

  async function fetchPatches() {
    for (const url of SOURCES) {
      const ctl = new AbortController();
      const timer = setTimeout(() => ctl.abort(), 8000);
      try {
        const res = await fetch(url, { signal: ctl.signal, cache: "no-store" });
        if (!res.ok) continue;
        const json = await res.json();
        if (json?.others?.DisableExp) return json;
      } catch {
      } finally {
        clearTimeout(timer);
      }
    }
    return null;
  }

  function compact(patches) {
    const o = patches.others;
    const strip = (g) =>
      Object.fromEntries(
        Object.entries(o[g] || {}).map(([k, e]) => [k, { name: e.name, value: e.value, version: e.version, disable: e.disable }]),
      );
    return { others: { DisableExp: strip("DisableExp"), EnableExp: strip("EnableExp"), CustomExp: strip("CustomExp") } };
  }

  let latest = null;

  async function loadPatches(force) {
    let cached = latest;
    try {
      cached = cached || JSON.parse(localStorage.getItem(CACHE_KEY) || "null");
    } catch {}
    if (!force && cached?.data && cached.at && Date.now() - cached.at < CACHE_TTL) return { data: cached.data, source: "cache" };
    const fresh = await fetchPatches();
    if (fresh) {
      const data = compact(fresh);
      latest = { at: Date.now(), data };
      try {
        localStorage.setItem(CACHE_KEY, JSON.stringify(latest));
      } catch {}
      return { data, source: "spotx" };
    }
    if (cached?.data) return { data: cached.data, source: "stale-cache" };
    return { data: FALLBACK, source: "bundled" };
  }

  async function setRemoteConfig(list) {
    const api = Spicetify.Platform?.RemoteConfigDebugAPI;
    const applied = [];
    const failed = [];
    if (api?.getProperties && api?.setOverride) {
      const props = await api.getProperties();
      for (const exp of list) {
        const ref = props.find((p) => p?.name === exp.name && (p?.source === "web" || !p?.source));
        if (!ref) continue;
        let value = exp.value;
        if (ref.type === "number") value = Number(value);
        else if (ref.type === "boolean") value = value === true || value === "true";
        if (ref.localValue === value) continue;
        try {
          await api.setOverride({ ref, value }, { autoRunOverrideEffects: true });
          applied.push(exp.name);
        } catch {
          failed.push(exp.name);
        }
      }
      return { applied, failed };
    }
    if (api?.setOverride) {
      for (const exp of list) {
        const type = typeof exp.value === "boolean" ? "boolean" : /^\d+$/.test(exp.value) ? "number" : "enum";
        const value = type === "number" ? Number(exp.value) : exp.value;
        try {
          await api.setOverride({ source: "web", type, name: exp.name }, value);
          applied.push(exp.name);
        } catch {
          failed.push(exp.name);
        }
      }
      return { applied, failed };
    }
    if (Spicetify.RemoteConfigResolver?.value?.setOverrides && typeof Spicetify.createInternalMap === "function") {
      const map = Object.fromEntries(list.map((e) => [e.name, e.value]));
      Spicetify.RemoteConfigResolver.value.setOverrides(Spicetify.createInternalMap(map));
      return { applied: list.map((e) => e.name), failed };
    }
    throw new Error("no remote config API");
  }

  let queue = Promise.resolve();

  function applyExperiments(force = false) {
    queue = queue.then(() => applyNow(force));
    return queue;
  }

  async function applyNow(force) {
    try {
      const ver = parseVersion(Spicetify.Platform?.version);
      const { data, source } = await loadPatches(force);
      const list = selectExperiments(data, ver);
      const { applied, failed } = await setRemoteConfig(list);
      state.experiments = { source, wanted: list.length, applied, failed };
      note("experiments", !failed.length, failed.length ? new Error(`Spotify refused ${failed.length} of ${list.length}`) : undefined);
      return state.experiments;
    } catch (e) {
      note("experiments", false, e);
      return null;
    }
  }

  function injectCss() {
    if (document.getElementById("adfree-css")) return;
    const style = document.createElement("style");
    style.id = "adfree-css";
    const upgrade = Spicetify.Locale?.get?.("upgrade.tooltip.title");
    const extra = upgrade && typeof upgrade === "string" ? [`button[title="${CSS.escape(upgrade)}"]`, `button[aria-label="${CSS.escape(upgrade)}"]`] : [];
    style.textContent = `${[...HIDE_CSS, ...extra].join(",")}{display:none !important}`;
    document.head.appendChild(style);
  }

  async function loadModules() {
    const queue = await waitFor(() => window.rspackChunk || window.webpackChunkclient_web || window.rspackChunkclient_web, 100, 50);
    if (!queue) return { cache: [], fns: [] };
    const req = queue.push([[Symbol(NAME)], {}, (r) => r]);
    const factories = new Set(Object.values(req.m));
    const cache = [];
    for (const id of Object.keys(req.m)) {
      try {
        cache.push(req(id));
      } catch {}
    }
    const fns = [];
    for (const mod of cache) {
      if (!mod || typeof mod !== "object") continue;
      let values;
      try {
        values = Object.values(mod);
      } catch {
        continue;
      }
      for (const v of values) {
        if (typeof v === "function" && !factories.has(v)) fns.push(v);
        else if (v && typeof v === "object") {
          try {
            for (const w of Object.values(v)) if (typeof w === "function" && !factories.has(w)) fns.push(w);
          } catch {}
        }
      }
    }
    return { cache, fns };
  }

  function makeClient(fns, ids, transport) {
    const C = fns.find((f) => ids.includes(f?.SERVICE_ID));
    return C ? new C(transport) : null;
  }

  async function runSteps(steps) {
    let failed = null;
    for (const step of steps) {
      try {
        await step();
      } catch (e) {
        failed = failed || e || new Error("unknown error");
      }
    }
    return failed;
  }

  async function startCore() {
    const { Platform } = Spicetify;
    const managers = await waitFor(() => (Platform?.AdManagers?.audio ? Platform.AdManagers : undefined));
    if (!managers) throw new Error("AdManagers not found");
    const user = Platform.UserAPI;
    const productState = user?._product_state || user?._product_state_service || Platform.ProductStateAPI?.productStateApi;
    if (!productState?.putOverridesValues) throw new Error("ProductState API not found");
    const ver = parseVersion(Platform.version);
    const bigint = cmp(ver, [1, 2, 82]) >= 0;
    const { cache, fns } = await loadModules();
    const transport = productState.transport;
    const slotsClient = makeClient(fns, ["spotify.ads.esperanto.slots.proto.Slots", "spotify.ads.esperanto.proto.Slots"], transport);
    const testingClient = makeClient(fns, ["spotify.ads.esperanto.testing.proto.Testing", "spotify.ads.esperanto.proto.Testing"], transport);
    const settingsClient =
      cache.find((m) => m?.settingsClient)?.settingsClient ||
      makeClient(fns, ["spotify.ads.esperanto.settings.proto.Settings", "spotify.ads.esperanto.proto.Settings"], transport);

    const forcePremium = async () => {
      try {
        await productState.putOverridesValues({ pairs: PRODUCT_PAIRS });
        note("productState", true);
      } catch (e) {
        note("productState", false, e);
      }
    };

    const disableManagers = async () => {
      const m = Platform.AdManagers;
      const off = async (x) => {
        if (typeof x?.disable === "function") await x.disable();
      };
      try {
        if (testingClient?.addPlaytime) await testingClient.addPlaytime({ seconds: -100000000000 });
        else await Spicetify.CosmosAsync?.post("sp://ads/v1/testing/playtime", { value: -100000000000 });
      } catch {}
      const failed = await runSteps([
        () => off(m.audio),
        () => {
          if (m.audio) m.audio.isNewAdsNpvEnabled = false;
        },
        () => off(m.billboard),
        () => m.leaderboard?.disableLeaderboard?.(),
        () => off(m.sponsoredPlaylist),
        () => off(m.inStreamApi),
        () => off(m.vto?.manager),
        () => {
          if (m.vto) m.vto.isNewAdsNpvEnabled = false;
        },
        () => off(m.embeddedAd?.embeddedAdManager),
      ]);
      note("adManagers", !failed, failed);
    };

    const muteSlot = async (slotId) => {
      if (!slotId) return;
      const zero = bigint ? 0n : "0";
      const steps = [
        () => managers.audio?.inStreamApi?.adsCoreConnector?.clearSlot?.(slotId),
        () => slotsClient?.clearAllAds?.({ slotId }),
        () => settingsClient?.updateAdServerEndpoint?.({ slotIds: [slotId], url: "http://localhost/no/thanks" }),
        () => settingsClient?.updateStreamTimeInterval?.({ slotId, timeInterval: zero }),
        () => settingsClient?.updateSlotEnabled?.({ slotId, enabled: false }),
        () => settingsClient?.updateDisplayTimeInterval?.({ slotId, timeInterval: zero }),
      ];
      const failed = await runSteps(steps);
      note(`slot:${slotId}`, !failed, failed);
    };

    let slots = [];
    try {
      if (slotsClient?.getSlots) slots = (await slotsClient.getSlots()).adSlots || [];
      else slots = (await Spicetify.CosmosAsync.get("sp://ads/v1/slots")) || [];
      note("slots", true);
    } catch (e) {
      note("slots", false, e);
    }
    const ids = [...new Set(slots.map((s) => s.slotId || s.slot_id).filter(Boolean))];
    state.slots = ids;

    const onSlot = (data) => {
      muteSlot(data?.adSlotEvent?.slotId);
      disableManagers();
    };
    for (const id of ids) {
      try {
        managers.audio.inStreamApi.adsCoreConnector.subscribeToSlot(id, onSlot);
      } catch {}
      muteSlot(id);
    }

    await forcePremium();
    await disableManagers();
    try {
      productState.subValues({ keys: Object.keys(PRODUCT_PAIRS) }, () => {
        forcePremium();
        disableManagers();
      });
    } catch {}
    setTimeout(() => ids.forEach(muteSlot), 5000);
  }

  function buildMenu(settings) {
    const { Menu } = Spicetify;
    if (!Menu?.SubMenu || !Menu?.Item) return;
    const toggles = [
      ["enabled", "Block ads"],
      ["hideUpsell", "Hide upgrade buttons and banners"],
      ["followSpotx", "Follow SpotX ad experiment list"],
    ];
    const items = toggles.map(
      ([key, label]) =>
        new Menu.Item(label, settings[key], (self) => {
          const s = readSettings();
          s[key] = !s[key];
          writeSettings(s);
          self.setState(s[key]);
          Spicetify.showNotification?.("Adfree: restart Spotify to apply this change");
        }),
    );
    items.push(
      new Menu.Item("Update SpotX list now", false, async () => {
        const done = await applyExperiments(true);
        let text = "could not reach SpotX, so the saved list stays in use";
        if (!done) text = "the SpotX list could not be applied";
        else if (done.failed.length) text = `Spotify refused ${done.failed.length} of the ${done.wanted} settings in the SpotX list`;
        else if (done.source === "spotx") text = `SpotX list is up to date (${done.applied.length} changed)`;
        Spicetify.showNotification?.(`Adfree: ${text}`, !done || done.failed.length > 0);
      }),
    );
    new Menu.SubMenu("Adfree", items).register();
  }

  await waitFor(() => Spicetify?.Platform && Spicetify?.Menu && Spicetify?.CosmosAsync);
  const settings = readSettings();
  buildMenu(settings);
  if (!settings.enabled) return;
  if (settings.hideUpsell) injectCss();
  try {
    await startCore();
    note("core", true);
  } catch (e) {
    note("core", false, e);
  }
  if (settings.followSpotx) {
    await applyExperiments(false);
    setTimeout(() => applyExperiments(false), 3000);
  }
})();
