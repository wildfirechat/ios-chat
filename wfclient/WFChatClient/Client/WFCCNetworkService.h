//
//  WFCCNetworkService.h
//  WFChatClient
//
//  Created by heavyrain on 2017/11/5.
//  Copyright © 2017年 WildFireChat. All rights reserved.
//

#ifndef WFCCNetworkService_h
#define WFCCNetworkService_h

#import <Foundation/Foundation.h>
#import "WFCCMessage.h"
#import "WFCCReadReport.h"
#import "WFCCDeliveryReport.h"

extern const NSString *SDKVERSION;
#pragma mark - 通知定义
//群组信息更新通知
extern NSString *kGroupInfoUpdated;
//群组成员更新通知
extern NSString *kGroupMemberUpdated;
//用户信息更新通知
extern NSString *kUserInfoUpdated;
//好友列表更新通知
extern NSString *kFriendListUpdated;
//好友请求信息更新通知
extern NSString *kFriendRequestUpdated;
//设置更新通知
extern NSString *kSettingUpdated;
//频道信息更新通知
extern NSString *kChannelInfoUpdated;
//用户在线状态更新通知
extern NSString *kUserOnlineStateUpdated;
//密聊状态更新通知
extern NSString *kSecretChatStateUpdated;
//密聊消息阅后即焚开始计时
extern NSString *kSecretMessageStartBurning;
//密聊消息阅后即焚完成
extern NSString *kSecretMessageBurned;
//域信息更新通知
extern NSString *kDomainInfoUpdated;
//加群邀请有更新
extern NSString *kJoinGroupRequestUpdated;

#pragma mark - 枚举值定义
/**
 连接状态
 
 - kConnectionStatusTimeInconsistent 服务器和客户端时间相差太大
 - kConnectionStatusNotLicensed  专业版IM服务没有授权或者授权过期，社区版不会有此状态
 - kConnectionStatusKickedoff 多端登录被迫下线。
 - kConnectionStatusSecretKeyMismatch 密钥错误
 - kConnectionStatusTokenIncorrect Token错误
 - kConnectionStatusServerDown 服务器关闭
 - kConnectionStatusRejected: 被拒绝
 - kConnectionStatusLogout: 退出登录
 - kConnectionStatusUnconnected: 未连接
 - kConnectionStatusConnecting: 连接中
 - kConnectionStatusConnected: 已连接
 - kConnectionStatusReceiving: 正在与服务同步数据中
 */
typedef NS_ENUM(NSInteger, ConnectionStatus) {
  kConnectionStatusTimeInconsistent = -9,
  kConnectionStatusNotLicensed = -8,
  //错误码kConnectionStatusKickedoff是IM服务2021.9.15之后的版本才支持，并且打开服务器端开关server.client_support_kickoff_event
  kConnectionStatusKickedoff = -7,
  kConnectionStatusSecretKeyMismatch = -6,
  kConnectionStatusTokenIncorrect = -5,
  kConnectionStatusServerDown = -4,
  kConnectionStatusRejected = -3,
  kConnectionStatusLogout = -2,
  kConnectionStatusUnconnected = -1,
  kConnectionStatusConnecting = 0,
  kConnectionStatusConnected = 1,
  kConnectionStatusReceiving = 2
};


/**
 在双网环境中，获取当前连接的网络类型。仅当长连接建立时是准确的。如果长连接未建立，此值为上一次长连接建立时的值
 
 - kConnectedNetworkType_Main 连接到主网络
 - kConnectedNetworkType_Backup 连接到备网络
 - kConnectedNetworkType_Unknown 未知

 */
typedef NS_ENUM(NSInteger, ConnectedNetworkType) {
  kConnectedNetworkType_Main = 1,
  kConnectedNetworkType_Unknown = 0,
  kConnectedNetworkType_Backup = -1,
};

/**
平台枚举值

 //Platform_Android = 2,
 //Platform_Windows = 3,
 //Platform_OSX = 4,
 //Platform_WEB = 5,
 //Platform_WX = 6,
 //Platform_Linux = 7,
 //Platform_iPad = 8,
 //Platform_APad = 9,
*/
#define Platform_iOS 1
#define Platform_iPad 8

    
#pragma mark - 连接状态&消息监听
/**
 连接状态的监听
 */
@protocol ConnectionStatusDelegate <NSObject>

/**
 连接状态变化的回调

 @param status 连接状态
 */
- (void)onConnectionStatusChanged:(ConnectionStatus)status;

@end

/**
 连接状态的监听
 */
@protocol ConnectToServerDelegate <NSObject>

/**
 开始连接到服务器的回调

 @param host  服务Host
 @param ip       服务ip
 @param port   服务端口
 */
- (void)onConnectToServer:(NSString *)host ip:(NSString *)ip port:(int)port;

/**
 成功连接到服务器的回调

 @param host  服务Host
 @param ip       服务ip
 @param port   服务端口
 @param mainNw  是否是主网
 */
- (void)onConnected:(NSString *)host ip:(NSString *)ip port:(int)port mainNw:(BOOL)mainNw;

@end

/**
 网络流量使用监听
 */
@protocol TrafficDataDelegate <NSObject>

/**
 网络产生流量的回调

 @param send  发送的字节数
 @param recv 收到的字节数
 */
- (void)onTrafficData:(int64_t)send recv:(int64_t)recv;

@end

/**
 消息接收的监听
 */
@protocol ReceiveMessageDelegate <NSObject>

/**
 接收消息的回调

 @param messages 收到的消息
 @param hasMore 是否还有待接受的消息，UI可以根据此参数决定刷新的时机
 */
- (void)onReceiveMessage:(NSArray<WFCCMessage *> *)messages hasMore:(BOOL)hasMore;

@optional
- (void)onRecallMessage:(long long)messageUid;
- (void)onDeleteMessage:(long long)messageUid;

/**
消息已送达到目标用户的回调

@param delivereds 送达报告
*/

- (void)onMessageDelivered:(NSArray<WFCCDeliveryReport *> *)delivereds;

/**
消息已读的监听
*/
- (void)onMessageReaded:(NSArray<WFCCReadReport *> *)readeds;
@end

/**
 接收消息前的拦截Filter
 */
@protocol ReceiveMessageFilter <NSObject>

/**
 是否拦截收到的消息

 @param message 消息
 @return 是否拦截，如果拦截该消息，则ReceiveMessageDelegate回调不会再收到此消息
 */
- (BOOL)onReceiveMessage:(WFCCMessage *)message;
@end

/**
 会议事件的监听
 */
@protocol ConferenceEventDelegate <NSObject>

/**
 会议事件的回调

 @param event 事件
 */
- (void)onConferenceEvent:(NSString *)event;
@end

@class WFCCUserOnlineState;
/**
 在线事件的监听
 */
@protocol OnlineEventDelegate <NSObject>

/**
 在线事件的回调

 @param events 事件
 */
- (void)onOnlineEvent:(NSArray<WFCCUserOnlineState *> *)events;
@end

@class WFCCUserInfo;
@class WFCCGroupInfo;
/**
 默认头像提供者
 */
@protocol WFCCDefaultPortraitProvider <NSObject>
/**
 获取用户的默认头像链接
 
 @param userInfo 用户信息
 @return 返回此用户的默认头像
 */
- (NSString *)userDefaultPortrait:(WFCCUserInfo *)userInfo;

/**
 获取名称的默认头像链接
 
 @param name 名称
 @return 返回此名称的默认头像
 */
- (NSString *)nameDefaultPortrait:(NSString *)name;

/**
 获取群组的默认头像链接
 
 @param groupInfo 群组信息
 @param memberInfos 群成员用户信息，只用前9名，可以只传入9名成员
 @return 返回此用户的默认头像
 */
- (NSString *)groupDefaultPortrait:(WFCCGroupInfo *)groupInfo memberInfos:(NSArray<WFCCUserInfo *> *)memberInfos;
@end

/**
 链接地址转换器，用于双网环境下媒体资源和头像等在不同网络下的转换
 */
@protocol WFCCUrlRedirector <NSObject>
/**
 转换链接地址

 @param originalUrl 原始链接地址
 @return 转换后的链接地址
 */
- (NSString *)redirect:(NSString *)originalUrl;
@end


#pragma mark - 连接服务
/**
 连接服务
 */
@interface WFCCNetworkService : NSObject

/**
 连接服务单例

 @return 连接服务单例
 */
+ (WFCCNetworkService *)sharedInstance;

/**
 连接状态监听
 */
@property(nonatomic, weak) id<ConnectionStatusDelegate> connectionStatusDelegate;

/**
 连接到服务监听
 */
@property(nonatomic, weak) id<ConnectToServerDelegate> connectToServerDelegate;

/**
 网络流量监听
 */
@property(nonatomic, weak) id<TrafficDataDelegate> trafficDataDelegate;

/**
 消息接收监听
 */
@property(nonatomic, weak) id<ReceiveMessageDelegate> receiveMessageDelegate;

/**
会议事件监听
*/
@property(nonatomic, weak) id<ConferenceEventDelegate> conferenceEventDelegate;

/**
在线事件监听
*/
@property(nonatomic, weak) id<OnlineEventDelegate> onlineEventDelegate;

/**
 默认头像提供者
 */
@property(nonatomic, weak)id<WFCCDefaultPortraitProvider> defaultPortraitProvider;

/**
 双网地址转换器
 */
@property(nonatomic, strong)id<WFCCUrlRedirector> urlRedirector;

/**
 记录每个会话的最后一个流式文本生成中的消息
 key: conversationKey (targetId_line), value: WFCCMessage
 */
@property(nonatomic, strong) NSMutableDictionary<NSString *, WFCCMessage *> *streamingTextGeneratingMessages;

/**
 当前是否处于登录状态
 */
@property(nonatomic, assign, getter=isLogined, readonly)BOOL logined;

/**
 当前的连接状态
 */
@property(nonatomic, assign, readonly)ConnectionStatus currentConnectionStatus;

/**
 当前登录的用户ID
 */
@property (nonatomic, strong, readonly)NSString *userId;

/**
 服务器时间与本地时间的差值
 */
@property(nonatomic, assign, readonly)long long serverDeltaTime;

/**
 当前服务是否连接到了主网络
 */
@property (nonatomic, assign, readonly)BOOL connectedToMainNetwork;

/**
 发送日志命令
 */
@property (nonatomic, strong)NSString *sendLogCommand;


/**
 设备是否以Pad平台登录
 */
@property (nonatomic, assign)BOOL isPad;

/**
 开启Log
 */
+ (void)startLog;

/**
 停止Log
 */
+ (void)stopLog;

/**
获取日志文件路径
*/
+ (NSArray<NSString *> *)getLogFilesPath;

/**
 使用国密加密。注意必须和服务器同时配置，否则无法连接。
 */
- (void)useSM4;

/**
 使用AES256加密。注意必须和服务器同时配置，否则无法连接。
 */
- (void)useAES256;

/**
 使用数据校验。开启后会对数据进行完整性校验。注意必须和服务器同时配置，否则无法连接。
 */
- (void)setDataVerify:(BOOL)enabled;

/**
 设置加密最大时间段（分钟）。注意必须和服务器同时配置，否则无法连接。
 */
- (void)setEncryptMaxMinutes:(int)minutes;

/**
 使用TCP的短连接。需要专业版IM服务支持。
 */
- (void)useTcpShortLink;

/**
 是否使用TCP的短连接。需要专业版IM服务支持。

 @return 是否使用TCP短连接
 */
- (BOOL)isTcpShortLink;

/**
 使用websocket连接。需要专业版IM服务支持（2026.9.11及之后的版本）。
 注意：必须在connect之前调用，协议栈初始化时会确定长连接的类型，之后再调用不会生效。

 @param useWebsocket 是否使用websocket
 */
- (void)setUseWebsocket:(BOOL)useWebsocket;

/**
 是否使用websocket连接。

 @return 是否使用websocket
 */
- (BOOL)isUseWebsocket;

/**
 不使用FTS搜索。仅在connect之前调用有效。
 */
- (void)noUseFts;
/**
 设置Lite模式。
 Lite模式下，协议栈不存储数据库，不同步所有信息，只能收发消息，接收消息只接收连接以后发送的消息。
 此函数只能在connect之前调用。
 
 @param isLiteMode 是否Lite模式
 */
- (void)setLiteMode:(BOOL)isLiteMode;

/**
 设置心跳时间，默认为270秒，可以设置为30-300之间的秒数。
 */
- (void)setHeartBeatInterval:(int)second;

/**
 设置低码率模式。
 低码率模式下，协议栈同步数据时以小包进行，能够解决在网络码率特别低时超时问题。
 此函数只能在connect之前调用。
 
 @param lowBPSMode 是否低码率模式
 */
- (void)setLowBPSMode:(BOOL)lowBPSMode;

/**
 设置在加入群组前是否清理群组的历史消息。默认为true。二次加入时会有影响。
 
 @param clrMsgWhenJoinGrp 是否清理加入之前的消息
 */
- (void)setClearMessageWhenJoinGroup:(BOOL)clrMsgWhenJoinGrp;

/**
 时间偏移。一般用于时间不正确的设置，可以设置时间偏移确保能够设备能够正常使用。时间是服务器时间-当前时间
 */
@property (nonatomic, assign)int timeOffset;
/**
 获取客户端id
 
 @return 客户端ID
 */
- (NSString *)getClientId;

/**
 连接服务器，需要注意token跟clientId是强依赖的，一定要调用getClientId获取到clientId，然后用这个clientId获取token，这样connect才能成功，如果随便使用一个clientId获取到的token将无法链接成功。另外不能多次connect，如果需要切换用户请先disconnect，然后3秒钟之后再connect（如果是用户手动登录可以不用等，因为用户操作很难3秒完成，如果程序自动切换请等3秒）

 @param userId 用户Id
 @param token 密码
 
 @return 返回上一次活动时间。如果间隔时间较长，可以加个第一次登录的等待提示界面，在等待时同步所有的用户信息/群组信息/频道信息等。
 */
- (int64_t)connect:(NSString *)userId token:(NSString *)token;

/**
 断开连接

 @param disablePush   是否停止推送，clearSession为YES时无意义。如果为true，session会变成disable状态，token会失效，必须重新获取token才能登录。
 @param clearSession 是否清除Session信息，如果清除本地历史消息将全部清除，且token失效无法再次登录，必须重新获取token才能进行登录。
 */
- (void)disconnect:(BOOL)disablePush clearSession:(BOOL)clearSession;

/**
 设置服务器地址信息。host可以是IP，可以是域名。如果IM服务是专业版IM服务，需要设置为IM服务绑定的地址。

 @param host 服务器地址
 */
- (void)setServerAddress:(NSString *)host;

/**
 设置当前设备的device token

 @param token 苹果APNs Device Token
 */
- (void)setDeviceToken:(NSString *)token;

/**
 设置当前设备的device token，可以指定推送类型，用来对接个推、极光等第三方推送。

 @param token 苹果APNs Device Token
 @param pushType 推送类型
 */
- (void)setDeviceToken:(NSString *)token pushType:(int)pushType;

/**
 设置当前设备的Voip device token
 
 @param token 苹果APNs Device Token
 */
- (void)setVoipDeviceToken:(NSString *)token;

/**
 添加消息拦截Filter

 @param filter 消息拦截Filter
 */
- (void)addReceiveMessageFilter:(id<ReceiveMessageFilter>)filter;

/**
 移除消息拦截Filter

 @param filter 消息拦截Filter
 */
- (void)removeReceiveMessageFilter:(id<ReceiveMessageFilter>)filter;

/**
 应用已经login且在后台的情况下，强制进行连接，确保后台连接5秒钟，用于voip推送后台刷新等场景。
 应用在前台情况下，此方法无效。
 */
- (void)forceConnect:(NSUInteger)second;

/**
 取消强制连接
 */
- (void)cancelForceConnect;

/**
 设置备选服务地址，仅专业版支持，一般用于政企单位内外网两种网络环境。请参考：https://docs.wildfirechat.cn/blogs/政企内外双网解决方案.html

 @param strategy 备选地址策略
 */
- (void)setBackupAddressStrategy:(int)strategy;

/**
 设置备选服务地址和端口，仅专业版支持，一般用于政企单位内外网两种网络环境

 @param host 备选服务器地址
 @param port 备选服务器端口
 */
- (void)setBackupAddress:(NSString *)host port:(int)port;

/**
 获取当前连接的网络类型

 @return 连接的网络类型
 */
- (ConnectedNetworkType)getConnectedNetworkType;

/**
 设置协议栈短连接User agent

 @param userAgent User agent
 */
- (void)setProtoUserAgent:(NSString *)userAgent;

/**
 添加协议栈短连接自定义header，value为空时清除该header

 @param header header名称
 @param value  header值
 */
- (void)addHttpHeader:(NSString *)header value:(NSString *)value;

/**
 设置协议栈短连接HTTP请求的prefix path

 @param prefixPath prefix path
 */
- (void)setHttpPrefixPath:(NSString *)prefixPath;

/**
 设置协议栈上传文件的HTTP请求的prefix path

 @param prefixPath prefix path
 */
- (void)setHttpUploadPrefixPath:(NSString *)prefixPath;

/**
 设置协议栈短连接HTTP请求及非预签名上传请求追加的query参数（如 @"sige=xxx&sige2=yyyy"），传空清除

 @param query query参数字符串
 */
- (void)setHttpQueryString:(NSString *)query;

/**
 设置代理，注意只能支持socks5代理，http代理无法支持，只有专业版支持此功能

 @param host     代理服务域名，host和ip至少要有一个有效值
 @param ip       代理服务IP地址，host和ip至少要有一个有效值
 @param port     代理服务端口
 @param username 代理账户
 @param password 代理密码
 */
- (void)setProxyInfo:(NSString *)host ip:(NSString *)ip port:(int)port username:(NSString *)username password:(NSString *)password;

/**
 获取协议栈版本

 @return 协议栈版本号
 */
- (NSString *)getProtoRevision;

/**
 使用TLS，需要专业版IM服务，且开启TLS。
 
 @param skipVerifyCert 本地是否跳过验证证书，一般用来自签名。
 @param certs 自签名证书列表。如果是公签，传nil。
 */
-(void)UseTls:(BOOL)skipVerifyCert selfSignedCerts:(NSArray<NSString *> *)certs;

@end

#endif
