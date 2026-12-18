//
//  Config.m
//  Wildfire Chat
//
//  Created by WF Chat on 2017/10/21.
//  Copyright © 2017年 WildFireChat. All rights reserved.
//

#import "WFCConfig.h"

//IM服务HOST，域名或者IP，注意不能带http头，也不能带端口。
//NSString *IM_SERVER_HOST = @"192.168.1.81";
//NSString *IM_SERVER_HOST = @"2409:8a00:32c0:1ee0:702d:f0c0:2e1b:4d10"; //ipv6地址，不能带[]和端口
NSString *IM_SERVER_HOST = @"im-bete-poc.lgdg.cc";

// 主网媒体地址前缀，双网环境下用于头像/媒体类消息的 URL 转换。
NSString *MAIN_MEDIA_URL_PREFIX = nil;
// 备网媒体地址前缀，双网环境下用于头像/媒体类消息的 URL 转换。
NSString *BACKUP_MEDIA_URL_PREFIX = nil;


// App Server默认使用的是8888端口，替换为自己部署的服务时需要注意端口别填错了，使用http访问appserver时，需要确保appserver的配置文件中的wfc.all_client_support_ssl参数为false
// 正式商用时，建议用https，确保token安全，可以使用nginx反向代理添加对ssl的支持。需要确保appserver的配置文件中的wfc.all_client_support_ssl参数为true
// 如果您使用web-chat，由于最新chrome浏览器的策略，只有使用https才能带上cookie访问appserver的接口，所以就必须使
// wfc.all_client_support_ssl为tue，所以客户端也必须使用https的应用服务地址

//NSString *APP_SERVER_ADDRESS = @"http://wildfirechat.net:8888";
//NSString *APP_SERVER_ADDRESS = @"http://[2409:8a00:32c0:1ee0:702d:f0c0:2e1b:4d10]:8888"; //ipv6地址要用这种方式
NSString *APP_SERVER_ADDRESS = @"https://im-bete-poc.lgdg.cc/app";
//应用服务备选地址，双网环境下使用。不需要双网时保持为 nil。
NSString *APP_SERVER_BACKUP_ADDRESS = nil;

//组织通讯录服务地址，如果没有部署，可以设置为nil。如果需要组织通讯录功能，请部署组织通讯录服务，然后这里填上组织通讯录服务地址。请注意不能写应用服务地址。
//组织通讯录服务开源在 https://gitee.com/wfchat/organization-platform
NSString *ORG_SERVER_ADDRESS = @"https://im-bete-poc.lgdg.cc/org";
//组织通讯录服务备选地址，双网环境下使用。
NSString *ORG_SERVER_BACKUP_ADDRESS = nil;

//接龙服务地址，如果没有部署，可以设置为nil。
NSString *COLLECTION_SERVER_ADDRESS = @"https://im-bete-poc.lgdg.cc/collection";
//接龙服务备选地址，双网环境下使用。
NSString *COLLECTION_SERVER_BACKUP_ADDRESS = nil;

//投票服务地址，如果没有部署，可以设置为nil。
//NSString *POLL_SERVER_ADDRESS = @"http://192.168.1.81:8082";
NSString *POLL_SERVER_ADDRESS = @"https://im-bete-poc.lgdg.cc/poll";
//投票服务备选地址，双网环境下使用。
NSString *POLL_SERVER_BACKUP_ADDRESS = nil;

// 网盘服务地址，如果没有部署，可以设置为nil。
//NSString *PAN_SERVER_ADDRESS = nil;   // 未部署网盘服务（原为野火开发机内网地址）
NSString *PAN_SERVER_ADDRESS = nil;          // 未部署网盘服务
//网盘服务备选地址，双网环境下使用。
NSString *PAN_SERVER_BACKUP_ADDRESS = nil;

//NSString *ARCHIVE_SERVER_ADDRESS = nil;   // 未部署归档服务（原为野火开发机内网地址）
NSString *ARCHIVE_SERVER_ADDRESS = nil;
//消息归档服务备选地址，双网环境下使用。
NSString *ARCHIVE_SERVER_BACKUP_ADDRESS = nil;
// Turn服务配置，用户音视频通话功能，详情参考 https://docs.wildfirechat.net/webrtc/
// 我们提供的服务能力有限，总体带宽仅3Mbps，只能用于用户测试和体验，为了保证测试可用，我们会不定期的更改密码。
// 上线时请一定要切换成你们自己的服务。可以购买腾讯云或者阿里云的轻量服务器，价格很便宜，可以避免影响到您的用户体验。
// 本环境（AIPLUS POC）为单端口化方案：janus 在内网，客户端经 TURN 中继接入
NSString *ICE_ADDRESS = @"turn:im-bete-poc.lgdg.cc:3478";
NSString *ICE_ADDRESS2 = @"turn:im-bete-poc.lgdg.cc:3479";   // 第二台 TURN（LB 入口 3479 → .134）
NSString *ICE_USERNAME = @"turnuser";
NSString *ICE_PASSWORD = @"WfPoc#2026Turn";

//用户协议和隐私政策，上线前请替换成您自己的内容
NSString *USER_PRIVACY_URL = @"https://example.com/user_privacy.html";
NSString *USER_AGREEMENT_URL = @"https://example.com/user_agreement.html";

NSString *FILE_TRANSFER_ID = @"wfc_file_transfer";

//如果想要关掉工作台，把WORK_PLATFORM_URL设置为nil就可以了。工作平台项目地址：https://gitee.com/wfchat/open-platform
//NSString *WORK_PLATFORM_URL = nil;
NSString *WORK_PLATFORM_URL = @"https://im-bete-poc.lgdg.cc/open/work.html";
//工作台备选地址，双网环境下使用。
NSString *WORK_PLATFORM_BACKUP_URL = nil;

//语音转文字服务地址。关于语音转文字信息请参考：https://gitee.com/wfchat/asr-api 。
//野火提供的测试服务会记录语音文件和转换后的文字，上线会有可能泄密风险。因此请确保务必上线时购买部署自己的语音转文字服务，或者设置为nil。
//NSString *ASR_SERVICE_URL = nil;
NSString *ASR_SERVICE_URL = @"https://im-bete-poc.lgdg.cc/asr/api/recognize";
//语音转文字服务备选地址，双网环境下使用。
NSString *ASR_SERVICE_BACKUP_URL = nil;

//实时语音输入服务地址。请配置为 asr-api 的实时语音识别地址，例如 wss://example.com/asr/api/stream。
//连接时会在 HTTP header authCode 中带上从 IM 服务获取的认证码。内网测试时也可以直连 wf-voice 的 WebSocket 地址（默认端口 12436），
//例如 ws://192.168.1.100:12436。wf-voice 本身没有鉴权，也不支持 wss，请勿直接暴露到公网。
NSString *ASR_STREAM_SERVICE_URL = @"wss://im-bete-poc.lgdg.cc/asr/api/stream";
//实时语音输入服务备选地址，双网环境下使用。
NSString *ASR_STREAM_SERVICE_BACKUP_URL = nil;

//有2种登录方式，手机号码+验证码登录 和 手机号码+密码登录。
//这个开关是否优先密码登录
BOOL Prefer_Password_Login = YES;

//发送日志命令，当发送此文本消息时，会把协议栈日志发送到当前会话中，为空时关闭此功能。
NSString *Send_Log_Command = @"*#marslog#";

//是否开启水印
BOOL ENABLE_WATER_MARKER = YES;

//是否开启滑动验证。如果关闭，需要在应用服务同步关闭。
BOOL ENABLE_SLIDE_VERIFY = YES;

//验证码登录成功后，是否弹出「修改密码」界面（app-server 返回 resetCode 时，用于把初始密码改成新密码）。
//默认关闭：验证码登录后直接进入主界面。
BOOL ENABLE_RESET_PASSWORD_AFTER_CODE_LOGIN = NO;

//AI机器人ID，可以在单聊或者群里@ 
NSString *AI_ROBOT = @"FireRobot";

//拨号机器人ID，点击该机器人会话进入拨号界面
NSString *DIALIN_ROBOT_ID = nil;//@"robotdialin";

//AI语音记录助手ID，在和该助手单聊中点击通话记录可查看语音记录
NSString *AI_MINUTES_ROBOT_ID = @"robotminutes";

//语音记录查看页面地址，如：http://192.168.1.81:8883/index.html
NSString *MINUTES_URL = nil;   // 未部署会议纪要服务（原为野火官方公网地址）
//语音记录查看页面备选地址，双网环境下使用。
NSString *MINUTES_BACKUP_URL = nil;

#pragma mark - 双网地址选择辅助函数

NSString *WFCSelectServer(NSString *main, NSString *backup) {
    if (!main.length && !backup.length) {
        return nil;
    }
    if (!backup.length) {
        return main;
    }
    if (!main.length) {
        return backup;
    }
    
    // 在 Extension 等未链接 WFChatClient 的场景下，直接返回主网地址
    Class networkServiceClass = NSClassFromString(@"WFCCNetworkService");
    if (!networkServiceClass) {
        return main;
    }
    
    id networkService = [networkServiceClass performSelector:@selector(sharedInstance)];
    NSInteger currentConnectionStatus = [[networkService valueForKey:@"currentConnectionStatus"] integerValue];
    if (currentConnectionStatus == 1) { // kConnectionStatusConnected
        BOOL connectedToMainNetwork = [[networkService valueForKey:@"connectedToMainNetwork"] boolValue];
        return connectedToMainNetwork ? main : backup;
    }
    
    // 未连接时无法判断主备网络，优先使用主网，主网未配置则使用备网
    return main ?: backup;
}

NSString *WFCGetAppServerAddress(void) {
    return WFCSelectServer(APP_SERVER_ADDRESS, APP_SERVER_BACKUP_ADDRESS);
}

NSString *WFCGetOrgServerAddress(void) {
    return WFCSelectServer(ORG_SERVER_ADDRESS, ORG_SERVER_BACKUP_ADDRESS);
}

NSString *WFCGetCollectionServerAddress(void) {
    return WFCSelectServer(COLLECTION_SERVER_ADDRESS, COLLECTION_SERVER_BACKUP_ADDRESS);
}

NSString *WFCGetPollServerAddress(void) {
    return WFCSelectServer(POLL_SERVER_ADDRESS, POLL_SERVER_BACKUP_ADDRESS);
}

NSString *WFCGetPanServerAddress(void) {
    return WFCSelectServer(PAN_SERVER_ADDRESS, PAN_SERVER_BACKUP_ADDRESS);
}

NSString *WFCGetArchiveServerAddress(void) {
    return WFCSelectServer(ARCHIVE_SERVER_ADDRESS, ARCHIVE_SERVER_BACKUP_ADDRESS);
}

NSString *WFCGetWorkPlatformUrl(void) {
    return WFCSelectServer(WORK_PLATFORM_URL, WORK_PLATFORM_BACKUP_URL);
}

NSString *WFCGetAsrServiceUrl(void) {
    return WFCSelectServer(ASR_SERVICE_URL, ASR_SERVICE_BACKUP_URL);
}

NSString *WFCGetAsrStreamServiceUrl(void) {
    return WFCSelectServer(ASR_STREAM_SERVICE_URL, ASR_STREAM_SERVICE_BACKUP_URL);
}

NSString *WFCGetMinutesUrl(void) {
    return WFCSelectServer(MINUTES_URL, MINUTES_BACKUP_URL);
}
